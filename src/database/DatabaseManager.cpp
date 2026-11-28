#include "DatabaseManager.h"

#include <QSqlQuery>
#include <QSqlError>
#include <QDebug>
#include <QStandardPaths>
#include <QDir>
#include <QVector>
#include <QDateTime>
#include <QHash>
#include <QVariantMap>
#include <algorithm>
#include <QFileInfo>


DatabaseManager::DatabaseManager(QObject* parent) : QObject(parent) {
	db = QSqlDatabase::addDatabase("QSQLITE");
    db.setDatabaseName("screentime.db");

    if (!db.open()) {
        qDebug() << "Database error:"
            << db.lastError().text();
    }
    else {
        qDebug() << "Database opened successfully at:" << db.databaseName();
        qDebug() << "Database path:"
            << QFileInfo(db.databaseName()).absoluteFilePath();
    }
}

bool DatabaseManager::InitializeDatabase() {
    /* check if the activity_sessions exists, if not
    then create the table*/

    if (!db.isOpen()) {
        return false;
    }
    
    QSqlQuery query(db);

    QString sql = R"(
        CREATE TABLE IF NOT EXISTS activity_sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            window_title TEXT NOT NULL,
            application_title TEXT NOT NULL,
            start_time TEXT NOT NULL,
            end_time TEXT NOT NULL,
            duration_ms INTEGER NOT NULL,
            category TEXT NOT NULL,
            process_id INTEGER,
            window_class TEXT,
            executable_path TEXT,
            process_error INTEGER
        )
    )";

    if (!query.exec(sql)) {
        qWarning() << "Failed to create table: " << query.lastError().text();
        return false;
    }
    return true;
}

qint64 DatabaseManager::AddSession(const activity_session& session) {

    qDebug() << "1. AddSession called";
    qDebug() << "2. Database is open:" << db.isOpen();
    qDebug() << "3. Database error:" << db.lastError().text();

    // check if its open
    if (!db.isOpen()) {
        qWarning() << "ADD SESSION FAILED: Database is not open";
        return -1;
    }
    QSqlQuery query(db);

    // add the session
    bool prepared = query.prepare(R"(
        INSERT INTO activity_sessions
            (window_title, application_title,
             start_time, end_time, duration_ms, category,
             process_id, window_class, executable_path, process_error)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    )");

    qDebug() << "5. Prepare successful:" << prepared;

    if (!prepared) {
        qWarning() << "PREPARE FAILED:"
            << query.lastError().text();
        return -1;
    }

    query.addBindValue(session.window_title);
    query.addBindValue(session.application_name);
    query.addBindValue(session.start_time.toUTC().toString(Qt::ISODateWithMs));
    query.addBindValue(session.end_time.toUTC().toString(Qt::ISODateWithMs));
    query.addBindValue(session.duration_ms);
    query.addBindValue(session.category);
    query.addBindValue(static_cast<quint32>(session.process_id));
    query.addBindValue(session.window_class);
    query.addBindValue(session.executable_path);
    query.addBindValue(static_cast<quint32>(session.process_error));

    qDebug() << "6. Bound value count:"
        << query.boundValues().size();

    qDebug() << "7. Executing INSERT";


    qDebug() << "8. INSERT SUCCESSFUL";

    if (!query.exec()) {
        qWarning() << "8. INSERT FAILED:"
            << query.lastError().text();

        qWarning() << "SQL:"
            << query.lastQuery();

        qWarning() << "Bound values:"
            << query.boundValues();

        return -1;
    }
    
    
    qDebug() << "SESSION SAVED SUCCESSFULLY";
    emit sessionAdded();
    return query.lastInsertId().toLongLong();
}

QVector<activity_session> DatabaseManager::GetSessionsBetween(
    const QDateTime& start_date,
    const QDateTime& end_date)
{
    qDebug() << "GetSessionsBetween() was called!";
    QVector<activity_session> sessions;

    // check if the database is open
    if (!db.isOpen()) {
        qWarning() << "Database is not open";
        return sessions;
    }
 
    // prepare the sql query
    QSqlQuery query(db);
    query.prepare(R"(
        SELECT id, window_title, application_title, start_time, 
               end_time, duration_ms, category
        FROM activity_sessions
        WHERE start_time >= ?
        AND end_time <= ?
        ORDER BY start_time ASC
    )");

    query.addBindValue(
        start_date.toUTC().toString(Qt::ISODateWithMs)
    );

    query.addBindValue(
        end_date.toUTC().toString(Qt::ISODateWithMs)
    );

    if (!query.exec()) {
        qWarning() << "Failed to retrieve sessions:"
            << query.lastError().text();

        return sessions;
    }

    while (query.next()) {
        activity_session session;
        /*
        qDebug() << "Retrieved session:"
            << session.id
            << session.window_title
            << session.application_name
            << session.duration_ms;
        */

        session.id = query.value(0).toInt();
        session.window_title = query.value(1).toString();
        session.application_name = query.value(2).toString();

        session.start_time = QDateTime::fromString(
            query.value(3).toString(),
            Qt::ISODateWithMs
        );

        session.end_time = QDateTime::fromString(
            query.value(4).toString(),
            Qt::ISODateWithMs
        );

        session.duration_ms = query.value(5).toLongLong();
        session.category = query.value(6).toString();

        sessions.append(session);
    }

    return sessions;

}

qint64 DatabaseManager::GetTotalScreenTime(
    const QDateTime& start_date,
    const QDateTime& end_date) {

    QVector<activity_session> sessions = GetSessionsBetween(start_date, end_date);

    qint64 total_ms = 0;

    for (const activity_session& session : sessions) {
        total_ms += session.duration_ms;
    }
    return total_ms;
}

QVariantList DatabaseManager::GetMostUsedApplications(
    const QDateTime& start_date,
    const QDateTime& end_date) 
{
    QVector<activity_session> sessions = GetSessionsBetween(start_date, end_date);

    QHash<QString, qint64> applications;

    for (const activity_session& session : sessions) {

        QString app_name = session.application_name;

        if ((app_name.isEmpty() || app_name == "Unknown") &&
            !session.window_title.isEmpty() &&
            session.window_title != "No title found") {

            app_name = session.window_title;
        }

        applications[app_name] += session.duration_ms;
    }


    QVariantList sorted_applications;

    for (auto it = applications.constBegin();
        it != applications.constEnd(); ++it) {

        QVariantMap app;

        app["application_name"] = it.key();
        app["duration_ms"] = it.value();

        sorted_applications.append(app);
    }

    std::sort(
        sorted_applications.begin(),
        sorted_applications.end(),
        [](const QVariant& a, const QVariant& b) {

            qint64 durationA = a.toMap().value("duration_ms").toLongLong();
            qint64 durationB = b.toMap().value("duration_ms").toLongLong();

            return durationA > durationB;
        }
    );
    return sorted_applications;


}