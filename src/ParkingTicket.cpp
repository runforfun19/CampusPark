#include "ParkingTicket.h"
#include <iostream>
#include <stdexcept>
#include <cmath>

ParkingTicket::ParkingTicket(std::string id, std::string plate, std::string space, int entry)
    : ticketID(id), registration(plate), spaceID(space), entryHour(entry) {
    if (entry < 0 || entry > 23) throw std::invalid_argument("Entry must be 0..23");
}
int ParkingTicket::duration(int exit) const {
    if (!active()) throw std::logic_error("Ticket already closed");
    if (exit <= entryHour || exit > 24)
        throw std::invalid_argument("Exit must be after entry and at most 24");
    return exit - entryHour;
}
void ParkingTicket::close(int exit, double amount) {
    duration(exit);
    if (!std::isfinite(amount) || amount <= 0) throw std::invalid_argument("Invalid fee");
    exitHour = exit;
    totalFee = amount;
}
void ParkingTicket::display() const {
    std::cout << ticketID << " " << registration << " " << spaceID << " entry " << entryHour;
    if (active()) std::cout << " Active\n";
    else std::cout << " Closed at " << exitHour << " RM" << totalFee << '\n';
}
