// --------------------------------------------------------------------
// PROYECTO INTEGRADOR FINAL (3B): Receptor de Ratio RLE en Binario
// Archivo: arduino/main.ino (Registros UART + GPIO con ASM inline AVR)
// --------------------------------------------------------------------

void uart_tx(uint8_t dato) {
  // Esperar hasta que el buffer de transmisión esté vacío (UDRE0 == 1)
  while (!(UCSR0A & (1 << UDRE0)));
  UDR0 = dato;
}

void mostrar_binario_asm(uint8_t valor) {
  // Puerto B tiene 6 bits disponibles (PB0..PB5 -> pines 8..13, máximo 63)
  uint8_t mascara = (valor > 63) ? 0b00111111 : (valor & 0b00111111);

  // Escribir la máscara directamente en PORTB (dirección de I/O 0x05)
  asm volatile (
    "out %0, %1\n\t"
    :
    : "I" (0x05), "r" (mascara)
  );
}

void setup() {
  // 1. Configurar PB0..PB5 (pines 8 al 13) como salidas
  DDRB |= 0b00111111;

  // 2. Configurar UART a 9600 baudios (reloj 16 MHz)
  UBRR0 = 103;
  UCSR0B = (1 << TXEN0) | (1 << RXEN0);   // Habilitar TX y RX
  UCSR0C = (1 << UCSZ01) | (1 << UCSZ00); // Formato 8N1

  // 3. Prueba visual rápida al encender (prende y apaga los 6 LEDs)
  mostrar_binario_asm(63);
  delay(350);
  mostrar_binario_asm(0);
}

void loop() {
  // Esperar a que llegue 1 byte por UART (bandera RXC0 == 1)
  while (!(UCSR0A & (1 << RXC0)));
  uint8_t ratio = UDR0;

  // Ignorar saltos de línea si pruebas desde el Monitor Serie
  if (ratio == '\r' || ratio == '\n') return;

  // Encender los LEDs según el valor binario del ratio
  mostrar_binario_asm(ratio);

  // Enviar confirmación 'K' de regreso a la PC (Handshake)
  uart_tx('K');
}
