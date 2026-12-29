#include "ParkingSpace.h"
#include <iostream>
#include <stdexcept>

ParkingSpace::ParkingSpace(std::string id) : spaceID(id) {
    if (id.empty()) throw std::invalid_argument("Missing space ID");
}
void ParkingSpace::occupySpace() {
    if (occupied) throw std::logic_error("Space occupied");
    occupied = true;
}
void ParkingSpace::releaseSpace() {
    if (!occupied) throw std::logic_error("Space already free");
    occupied = false;
}
void ParkingSpace::displaySpaceInfo() const {
    std::cout << spaceID << (occupied ? " Occupied" : " Available") << '\n';
}
