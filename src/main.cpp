#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QDebug>
#include <QDate>
#include <QTime>
#include <QDateTime>
#include "core/ActivityTracker.h"
#include <Windows.h>

int main(int argc, char* argv[])
{
	QGuiApplication app(argc, argv);
	QQmlApplicationEngine engine;
	OutputDebugStringW(L"TEST: main.cpp is executing!\n");

	DatabaseManager database;
	if (!database.InitializeDatabase()) {
		qCritical() << "Failed to initialize database";
		return 1;
	}
	//
	QDate selected_date = QDate::currentDate();

	QDateTime start_date(
		selected_date,
		QTime(0, 0),
		QTimeZone::systemTimeZone()
	);

	QDateTime end_date = start_date.addDays(1);

	QVector<activity_session> sessions =
		database.GetSessionsBetween(start_date, end_date);
	qDebug() << "Total sessions retrieved:" << sessions.size();

	for (const activity_session& session : sessions) {
		qDebug() << "ID:" << session.id
			<< "Window:" << session.window_title
			<< "Application:" << session.application_name
			<< "Duration:" << session.duration_ms;
	}
	//
	ActivityTracker tracker(database);

	engine.rootContext()->setContextProperty("databaseManager", &database);
	engine.loadFromModule("ScreenTimeTracker", "Main");

	if (engine.rootObjects().isEmpty()) return 1;


	tracker.InitializeActivityTracker();
	int result = app.exec();

	tracker.QuitActivityTracker();

	return result;

}