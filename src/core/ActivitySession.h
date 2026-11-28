#pragma once

#include <QString>
#include <QDateTime>
#include <QtTypes>
#include <cstdint>


struct activity_session {
    int id =0;
    QString window_title= "";
    QString application_name = "";
    QDateTime start_time;
    QDateTime end_time;
    qint64 duration_ms =0;
    QString category = "";

    std::uint32_t process_id = 0;
    QString executable_path;
    QString window_class;
    std::uint32_t process_error = 0;
};