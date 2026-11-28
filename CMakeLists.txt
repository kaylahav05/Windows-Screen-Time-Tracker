
cmake_minimum_required(VERSION 3.21)

project(WindowsScreenTimeTracker VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.12 REQUIRED COMPONENTS Quick Sql)

qt_standard_project_setup(REQUIRES 6.8)

qt_add_executable(WindowsScreenTimeTracker
    WIN32
    src/main.cpp
    src/core/ActivityTracker.h
    src/core/ActivityTracker.cpp
    src/database/DatabaseManager.h
    src/database/DatabaseManager.cpp

)

qt_add_qml_module(WindowsScreenTimeTracker
    URI ScreenTimeTracker
    VERSION 1.0
    QML_FILES
        qml/Main.qml
)

target_link_libraries(WindowsScreenTimeTracker
    PRIVATE 
        Qt6::Quick
        Qt6::Sql
        user32
)
