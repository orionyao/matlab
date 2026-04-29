# This is a code to act as the recipient of serial messages sent by the MCU and forward it to the appropriate service (e.g. the app or facial recognition). It also receives messages from the app and forwards it to the MCU.
import serial # Serial communiation between the MCU
import socket # Local host to listen for data on certain sockets
import time # Used for suspending the program

SERIAL_PORT = 'COM3'  

# Hosts the two services (app and facial recognition) to listen on certain ports to broadcast the serial messages from the MCU,
# allowing them to listen on these ports.
MATLAB_PORTS = [  
    ('localhost', 5001), # Client
    ('localhost', 5002)  # Facial recognition
]


try:
    # Set up the connections
    clientSocket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    clientSocket.bind(MATLAB_PORTS[0])

    facialRecognitionSocket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    facialRecognitionSocket.bind(MATLAB_PORTS[1])


    connection = serial.Serial( SERIAL_PORT, 9600, timeout=None ) # timeout=None will suspend the data until something is received to be more efficient
    while connection.is_open:
        # If there is bits waiting then process it
        if connection.in_waiting > 0:
            data = connection.read_until('\n')
            id = data[0:3]

            if id == "CLI":
                clientSocket.send(data[3:])
            elif id == "FAC":
                facialRecognitionSocket.send(data[3:])
            elif id == "MCU": # MCU:notification,red,wrweufhsdeihuhf
                connection.write(data[3:])
            else:
                print("Received data with invalid ID: " + data)



except Exception as e:
    print("Connection was terminated by an error: " + e)

finally:
    # Close all the connections and ports for cleanup
    connection.close()
    clientSocket.close()
    facialRecognitionSocket.close()