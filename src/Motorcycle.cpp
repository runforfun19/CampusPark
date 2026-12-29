#include "Motorcycle.h"

double Motorcycle::calculateFee(int hours) const {
    validateHours(hours);
    return 1.0 * hours;
}