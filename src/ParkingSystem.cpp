#include <cmath>
#include "ParkingSystem.h"
#include <stdexcept>
#include <iomanip>
#include <sstream>

ParkingSystem::ParkingSystem() {
    for (char zone : std::string("ABC")) for (int i=1;i<=8;++i) {
        auto id = std::string(1,zone)+"0"+std::to_string(i);
        spaces.try_emplace(id,id);
    }
}
void ParkingSystem::registerVehicle(std::unique_ptr<Vehicle> vehicle) {
    if (!vehicle) throw std::invalid_argument("Missing vehicle");
    auto plate = vehicle->getRegistrationNumber();
    if (!vehicles.try_emplace(plate, std::move(vehicle)).second)
        throw std::invalid_argument("Duplicate registration");
}
const Vehicle& ParkingSystem::viewVehicle(const std::string& plate) const {
    auto first = plate.find_first_not_of(" \t\r\n\f\v");
    if (first == std::string::npos) throw std::invalid_argument("Missing plate");
    auto key = plate.substr(first, plate.find_last_not_of(" \t\r\n\f\v") - first + 1);
    for (auto& c : key) if (c >= 'a' && c <= 'z') c -= 'a' - 'A';
    auto it = vehicles.find(key);
    if (it == vehicles.end()) throw std::invalid_argument("Unknown plate");
    return *it->second;
}
const ParkingTicket& ParkingSystem::parkVehicle(const std::string& plate,
                                               const std::string& space, int entry) {
    const auto& key = viewVehicle(plate).getRegistrationNumber();
    if (!spaces.contains(space)) throw std::invalid_argument("Unknown space");
    auto& spot = spaces.at(space);
    if (!spot.isAvailable()) throw std::logic_error("Space occupied");
    for (const auto& [id,t] : tickets)
        if (t.active() && t.plate() == key) throw std::logic_error("Already parked");
    std::ostringstream number;
    number << 'T' << std::setw(3) << std::setfill('0') << tickets.size()+1;
    auto id = number.str();
    // Finish validation and allocation before marking the space occupied.
    auto [it, inserted] = tickets.try_emplace(id, id, key, space, entry);
    if (!inserted) throw std::logic_error("Duplicate ticket ID");
    spot.occupySpace();
    return it->second;
}
const ParkingTicket& ParkingSystem::viewTicket(const std::string& id) const {
    if (!tickets.contains(id)) throw std::invalid_argument("Unknown ticket");
    return tickets.at(id);
}
double ParkingSystem::calculateParkingFee(const std::string& id, int exit) const {
    const auto& t = viewTicket(id);
    return viewVehicle(t.plate()).calculateFee(t.duration(exit));
}
bool ParkingSystem::exitVehicle(const std::string& id, int exit, bool confirmed, int discount) {
    if(discount!=0 && discount!=10 && discount!=20) throw std::invalid_argument("Invalid discount");
    double amount = calculateParkingFee(id, exit);
    if (!confirmed) return false;
    auto& ticket = tickets.at(id);
    auto& spot = spaces.at(ticket.space());
    if (spot.isAvailable()) throw std::logic_error("Inconsistent occupancy");
    ticket.close(exit, amount*(100-discount)/100);
    spot.releaseSpace();
    return true;
}
Summary ParkingSystem::displaySummary() const {
    Summary s;
    s.registered = vehicles.size();
    for (const auto& [id,spot] : spaces)
        if (spot.isAvailable()) ++s.available;
        else ++s.occupied;
    for (const auto& [id,t] : tickets) {
        if (t.active()) continue;
        ++s.completed;
        s.revenue += t.fee();
    }
    s.revenue=std::round(s.revenue*100)/100;
    return s;
}
