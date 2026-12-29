#pragma once
#include "Vehicle.h"
#include "ParkingSpace.h"
#include "ParkingTicket.h"
#include <map>
#include <memory>

struct Summary {
    std::size_t registered{}, available{}, occupied{}, completed{};
    double revenue{};
    bool operator==(const Summary&) const = default;
};

class ParkingSystem {
    std::map<std::string, std::unique_ptr<Vehicle>> vehicles;
    std::map<std::string, ParkingSpace> spaces;
    std::map<std::string, ParkingTicket> tickets;
public:
    ParkingSystem();
    void registerVehicle(std::unique_ptr<Vehicle> vehicle);
    const Vehicle& viewVehicle(const std::string& plate) const;
    const auto& history() const { return tickets; }
    const auto& registry() const { return vehicles; }
    const auto& viewParkingSpaces() const { return spaces; }
    const ParkingTicket& parkVehicle(const std::string& plate, const std::string& space, int entry);
    const ParkingTicket& viewTicket(const std::string& id) const;
    double calculateParkingFee(const std::string& id, int exit) const;
    bool exitVehicle(const std::string& id, int exit, bool confirmed, int discount=0);
    Summary displaySummary() const;
};
