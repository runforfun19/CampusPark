cmake_minimum_required(VERSION 3.21)
project(CampusPark LANGUAGES CXX)

find_package(Qt6 6.5 REQUIRED COMPONENTS Network Sql Quick QuickControls2)
set(CMAKE_AUTOMOC ON)

add_executable(CampusPark
    src/main.cpp
    src/Car.cpp
    src/Motorcycle.cpp
    src/Vehicle.cpp
    src/ParkingSystem.cpp
    src/ParkingSpace.cpp
    src/ParkingTicket.cpp
)

target_include_directories(CampusPark PRIVATE include)
target_compile_features(CampusPark PRIVATE cxx_std_20)

target_link_libraries(CampusPark PRIVATE
    Qt6::Network
    Qt6::Sql
    Qt6::Quick
    Qt6::QuickControls2
)

qt6_add_resources(CampusPark screens
    PREFIX "/"
    FILES
        qml/Main.qml
        qml/BaseWindow.qml
        qml/Insights.qml
        qml/VehicleIcon.qml
        qml/DriveLane.qml
        qml/CapacityMeter.qml
        qml/ZoneHeader.qml
)
