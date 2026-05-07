/*
 * Drone Telemetry Receiver (STM32 HAL)
 * Platform: STM32F4xx (Configurable for other STM32 families)
 * Function: Listens for commands and sends telemetry data
 */

#include "stm32f4xx_hal.h" // Change to your STM32 variant (f1, f3, f4, etc.)

// Buffer size for incoming commands
#define RX_BUFFER_SIZE 64

// UART Handle - Must be initialized in main.c or passed to these functions
extern UART_HandleTypeDef
    huart2; // Change to your UART instance (huart1, huart2, etc.)

char rx_buffer[RX_BUFFER_SIZE];
int rx_index = 0;

// Telemetry Data Structure
typedef struct {
  float altitude;      // meters
  float speed;         // m/s
  float battery_level; // percentage (0-100)
  int is_armed;        // 0 = disarmed, 1 = armed
} TelemetryData;

// Global telemetry data
TelemetryData telemetry = {0.0f, 0.0f, 100.0f, 0};

// Custom string comparison (replaces strcmp from string.h)
int str_compare(const char *str1, const char *str2) {
  while (*str1 && (*str1 == *str2)) {
    str1++;
    str2++;
  }
  return *(unsigned char *)str1 - *(unsigned char *)str2;
}

// Custom string length (replaces strlen from string.h)
int str_length(const char *str) {
  int len = 0;
  while (str[len] != '\0') {
    len++;
  }
  return len;
}

// Simple float to string conversion (limited precision)
void float_to_string(float value, char *buffer, int decimal_places) {
  int int_part = (int)value;
  float frac_part = value - int_part;

  // Handle negative numbers
  if (value < 0) {
    *buffer++ = '-';
    int_part = -int_part;
    frac_part = -frac_part;
  }

  // Convert integer part
  int divisor = 1;
  int temp = int_part;
  while (temp >= 10) {
    divisor *= 10;
    temp /= 10;
  }

  while (divisor > 0) {
    *buffer++ = '0' + (int_part / divisor);
    int_part %= divisor;
    divisor /= 10;
  }

  // Add decimal point
  *buffer++ = '.';

  // Convert fractional part
  for (int i = 0; i < decimal_places; i++) {
    frac_part *= 10;
    *buffer++ = '0' + (int)frac_part;
    frac_part -= (int)frac_part;
  }

  *buffer = '\0';
}

// UART Initialization (Call this from main after HAL_UART_Init)
void UART_Init(UART_HandleTypeDef *huart, uint32_t baud_rate) {
  // UART is typically initialized via STM32CubeMX or in main.c
  // This function can be used for additional configuration if needed
  huart->Init.BaudRate = baud_rate;
  HAL_UART_Init(huart);
}

// UART Send function using HAL
void UART_Send(const char *message) {
  uint16_t len = (uint16_t)str_length(message);
  HAL_UART_Transmit(&huart2, (uint8_t *)message, len, HAL_MAX_DELAY);
}

// Send Telemetry Data in CSV format: TELEM,<altitude>,<speed>,<battery>
void Send_Telemetry() {
  char buffer[64];
  char alt_str[16], spd_str[16], bat_str[16];

  // Convert floats to strings
  float_to_string(telemetry.altitude, alt_str, 1);
  float_to_string(telemetry.speed, spd_str, 1);
  float_to_string(telemetry.battery_level, bat_str, 1);

  // Build telemetry message
  char *ptr = buffer;
  const char *prefix = "TELEM,";
  while (*prefix)
    *ptr++ = *prefix++;

  const char *alt_ptr = alt_str;
  while (*alt_ptr)
    *ptr++ = *alt_ptr++;
  *ptr++ = ',';

  const char *spd_ptr = spd_str;
  while (*spd_ptr)
    *ptr++ = *spd_ptr++;
  *ptr++ = ',';

  const char *bat_ptr = bat_str;
  while (*bat_ptr)
    *ptr++ = *bat_ptr++;

  *ptr++ = '\r';
  *ptr++ = '\n';
  *ptr = '\0';

  UART_Send(buffer);
}

// Function to process received command
void Process_Command(char *command) {
  if (str_compare(command, "CONNECT") == 0) {
    UART_Send("ACK\r\n");
  } else if (str_compare(command, "ARM") == 0) {
    telemetry.is_armed = 1;
    telemetry.altitude = 0.5f; // Initial hover height
    UART_Send("ARMED\r\n");
  } else if (str_compare(command, "DISARM") == 0) {
    telemetry.is_armed = 0;
    telemetry.altitude = 0.0f;
    telemetry.speed = 0.0f;
    UART_Send("DISARMED\r\n");
  } else if (str_compare(command, "LAND") == 0) {
    telemetry.altitude = 0.0f;
    UART_Send("LANDING\r\n");
  } else if (str_compare(command, "STATUS") == 0) {
    Send_Telemetry();
  } else {
    // Handle other commands or send error
    UART_Send("UNKNOWN\r\n");
  }
}

// Main Loop logic to be called continuously in main while(1) loop
void Drone_Receiver_Loop(char input_char) {
  // Process incoming characters one by one
  if (input_char == '\n' || input_char == '\r') {
    rx_buffer[rx_index] = '\0'; // Null terminate string
    if (rx_index > 0) {
      // Process the command
      Process_Command(rx_buffer);
    }
    rx_index = 0; // Reset buffer
  } else {
    if (rx_index < RX_BUFFER_SIZE - 1) {
      rx_buffer[rx_index++] = input_char;
    }
  }
}

// UART Receive Callback (Call this from HAL_UART_RxCpltCallback)
void Drone_UART_RxCallback(uint8_t received_byte) {
  Drone_Receiver_Loop((char)received_byte);
}

// Periodic Telemetry Update (Call this every 500ms from a timer)
void Drone_Telemetry_Update() {
  // Simulate telemetry changes (replace with real sensor readings)
  if (telemetry.is_armed) {
    // Simulate battery drain
    if (telemetry.battery_level > 0) {
      telemetry.battery_level -= 0.1f;
    }

    // Simulate altitude fluctuation
    telemetry.altitude += 0.1f;
    if (telemetry.altitude > 50.0f)
      telemetry.altitude = 50.0f;

    // Simulate speed
    telemetry.speed = 5.0f;
  }

  // Send telemetry data
  Send_Telemetry();
}
