#pragma once

#include <QSqlDatabase>
#include <QString>
#include <QDateTime>
#include <QVector>
#include "../core/ActivitySession.h"

class DatabaseManager : public QObject {
	Q_OBJECT
public:
	explicit DatabaseManager(QObject* parent = nullptr);
	bool InitializeDatabase();
	qint64 AddSession(const activity_session& session);
	QVector<activity_session> GetSessionsBetween(
		const QDateTime& start_date,
		const QDateTime& end_date);
	Q_INVOKABLE qint64 GetTotalScreenTime(
		const QDateTime& start_date,
		const QDateTime& end_date);
	Q_INVOKABLE QVariantList GetMostUsedApplications(
		const QDateTime& start_date,
		const QDateTime& end_date);


signals:
	void sessionAdded();

private:
	QSqlDatabase db;
};
