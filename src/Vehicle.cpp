#include "Vehicle.h"
#include <iostream>
#include <stdexcept>

namespace {
std::string trim(const std::string& value) {
    constexpr auto spaces = " \t\r\n\f\v";
    auto first = value.find_first_not_of(spaces);
    if (first == std::string::npos)
        throw std::invalid_argument("Plate and owner must both be provided");
    return value.substr(first, value.find_last_not_of(spaces) - first + 1);
}
}

Vehicle::Vehicle(std::string plate, std::string owner)
    : registrationNumber(trim(plate)), ownerName(trim(owner)) {
    for (char& c : registrationNumber)
        if (c >= 'a' && c <= 'z') c = static_cast<char>(c - 'a' + 'A');
}

void Vehicle::validateHours(int hours) {
    if (hours <= 0) throw std::invalid_argument("Hours must be positive");
}

void Vehicle::displayVehicleInfo() const {
    std::cout << getVehicleType() << " | " << registrationNumber
              << " | " << ownerName << '\n';
}
