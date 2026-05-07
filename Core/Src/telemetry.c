#include "telemetry.h"
#include <stdio.h>
#include <string.h>

/* Global telemetry instance definition */
TelemetryData_t g_telemetry;

/**
 * @brief Initialize telemetry data
 */
void Telemetry_Init(void) {
  memset(&g_telemetry, 0, sizeof(TelemetryData_t));
  g_telemetry.battery = 100.0f;
}

/**
 * @brief Update telemetry data (Mock simulation)
 */
void Telemetry_Update(void) {
  if (g_telemetry.is_armed) {
    g_telemetry.altitude += 0.1f;
    g_telemetry.speed = 5.2f;
    g_telemetry.battery -= 0.01f;
    if (g_telemetry.battery < 0)
      g_telemetry.battery = 0;
  } else {
    g_telemetry.altitude = 0.0f;
    g_telemetry.speed = 0.0f;
  }
}

/**
 * @brief Serialize telemetry to string for transmission
 */
void Telemetry_Serialize(uint8_t *buffer, uint16_t *size) {
  // Format: TELEM,ALT,SPD,BAT,ARMED\r\n
  int len = sprintf((char *)buffer, "TELEM,%.1f,%.1f,%.1f,%d\r\n",
                    g_telemetry.altitude, g_telemetry.speed,
                    g_telemetry.battery, g_telemetry.is_armed);
  *size = (uint16_t)len;
}
