# Proyecto Integrador Final — Compresor y Descompresor de Archivos (RLE) [Proyecto 3B]

## Integrantes
- **Torres Enriquez Braulio Adan**
- **22490366**
  - Desarrollo del motor de compresión y descompresión RLE en ensamblador x86-64 (`pc/main.asm`), manejo de archivos mediante la API de Windows (`CreateFileA`, `ReadFile`, `WriteFile`) y cálculo del ratio de compresión.
- **Revilla Moraila Joel Alberto**
- **23490369**
  - Implementación de la comunicación serie bidireccional UART (Win32 DCB en PC y registros `UBRR0`/`UCSR0` en ATmega328P), programación en ensamblador inline AVR (`out` sobre `PORTB`) y armado físico del circuito de 6 LEDs en binario (`arduino/main.ino`).

## Descripción
Sistema híbrido de alto rendimiento compuesto por una aplicación de consola en ensamblador x86-64 para Windows que lee `original.txt`, lo comprime mediante el algoritmo *Run-Length Encoding* (RLE) hacia `comprimido.rle` y verifica su integridad reconstruyendo `descomprimido.txt`. Posteriormente, transmite el porcentaje de compresión por UART (9600 baudios, 8N1) hacia un Arduino Uno con handshake bidireccional (`'K'`), desplegando el ratio en binario de 6 bits mediante LEDs conectados a los pines digitales 8–13 (`PB0`–`PB5`).

## Estructura del repositorio
```text
/
├── pc/               # Código en ensamblador x86-64 (UASM + GoLink)
│   └── main.asm
├── arduino/          # Código del Arduino (Registros C + ASM inline AVR)
│   └── main.ino
├── docs/             # Documentación adicional y pruebas
├── diagramas/        # Diagramas de flujo y esquema de conexión de LEDs
└── README.md         # Este archivo
```

## Cómo compilar y ejecutar

### PC (Windows)
1. Colocar un archivo de texto de prueba llamado `original.txt` dentro de la carpeta `pc/`.
2. Verificar en `pc/main.asm` que la variable `com_port` coincida con el puerto asignado al Arduino (por defecto `\\.\COM3`).
3. Abrir la terminal en `pc/`, ensamblar, enlazar y ejecutar:
```cmd
uasm64 -win64 main.asm
GoLink.exe main.obj kernel32.dll /fo main.exe /console /entry main
main.exe
```

### Arduino
1. Conectar 6 LEDs con resistencias de 220 Ω a GND en los pines digitales **8, 9, 10, 11, 12 y 13** (`PB0` a `PB5`, ordenados del bit menos significativo al más significativo).
2. Abrir `arduino/main.ino` en el IDE de Arduino.
3. Seleccionar placa: **Arduino Uno** y el puerto COM correspondiente.
4. Subir el código a la placa (cerrar el Monitor Serie antes de ejecutar `main.exe` en la PC).

## Declaración de IA
"Declaro que hemos utilizado herramientas de IA para comprender la lógica del algoritmo Run-Length Encoding (RLE), estructurar las llamadas a la API de Windows (archivos y puerto serie DCB) en ensamblador x86-64 y configurar los registros UART y salida GPIO con ensamblador inline en Arduino. Todo el código ha sido depurado y comprendido por el equipo. Adjuntamos los prompts principales como evidencia."

## Prompts utilizados (si aplica)
- **Prompt 1:** "Vamos a realizar el proyecto 3B 'Compresor y descompresor de archivos (RLE)'. Vamos primero haciendo el archivo .asm, explícame qué es lo que estamos haciendo y qué queremos realizar paso a paso guiandonos como un profesor de Lenguajes de interfaz."
- **Prompt 2:** "Enseñame un diagrama para conectar los LEDs con ArduinoUNO, para mostrar los resultados de la practica"


## Video de demostración
https://youtu.be/1HWYM2ogpdc?si=96y_fQXUKXW4KEa0

## Checkpoints
- [x] Entrega Final (Semana 16)
