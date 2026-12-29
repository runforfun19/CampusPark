#pragma once
#include <string>

class ParkingTicket {
    std::string ticketID, registration, spaceID;
    int entryHour, exitHour = -1;
    double totalFee = 0;
public:
    ParkingTicket(std::string id, std::string plate, std::string space, int entry);
    const std::string& id() const { return ticketID; }
    const std::string& plate() const { return registration; }
    const std::string& space() const { return spaceID; }
    int entry() const { return entryHour; }
    int exitTime() const { return exitHour; }
    double fee() const { return totalFee; }
    bool active() const { return exitHour == -1; }
    int duration(int exit) const;
    void close(int exit, double amount);
    void display() const;
};
