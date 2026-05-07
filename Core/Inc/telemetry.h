#ifndef TELEMETRY_H
#define TELEMETRY_H

#include <stdint.h>

/**
 * @brief Telemetry Data Structure
 */
typedef struct {
  float altitude;    // Altitude in meters
  float speed;       // Speed in m/s
  float battery;     // Battery percentage 0-100
  float temperature; // System temperature
  uint8_t is_armed;  // 1 if armed, 0 if disarmed
  uint8_t gps_fix;   // Number of satellites
} TelemetryData_t;

/* Global telemetry instance */
extern TelemetryData_t g_telemetry;

/* Function Prototypes */
void Telemetry_Init(void);
void Telemetry_Update(void);
void Telemetry_Serialize(uint8_t *buffer, uint16_t *size);

#endif // TELEMETRY_H
