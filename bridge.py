# This is a code to act as the recipient of serial messages sent by the MCU and forward it to the appropriate service (e.g. the app or facial recognition). It also receives messages from the app and forwards it to the MCU.
import serial # Serial communiation between the MCU
import socket # Local host to listen for data on certain sockets
import time # Used for suspending the program
import select # Checks through sockets and verifies if they are able to connect

SERIAL_PORT = 'COM3'  

# Hosts the two services (app and facial recognition) to listen on certain ports to broadcast the serial messages from the MCU,
# allowing them to listen on these ports.
MATLAB_PORTS = [  
    ('localhost', 5001), # Client
    ('localhost', 5002)  # Facial recognition
]


# Set up the serial
print("Attempting to connect to the MCU...")
mcuSerial = serial.Serial( SERIAL_PORT, 9600, timeout=None ) # timeout=None will suspend the data until something is received to be more efficient
print("Successfully connected to the MCU.")
mcuSerial.dtr = True
mcuSerial.rts = True

# Set up the client connection with TCP
clientSocket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
clientSocket.bind(MATLAB_PORTS[0])
clientSocket.listen(1)
print("Attempting connection to client...")
clientConnection, clientIP = clientSocket.accept()
print("Successfully connected to the client.")

# Set up the facial recognition connection with TCP
facialRecognitionSocket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
facialRecognitionSocket.bind(MATLAB_PORTS[1])
facialRecognitionSocket.listen(1)
print("Attempting connection to the facial recognition...")
frConnection, frIP = facialRecognitionSocket.accept()
print("Successfully connected to the facial recognition.")

try:
    print("Begun listening...")
    
    while True:
        data = ""
        receivedData = False
        # Iterate through each connection and check if it has read anything (timout of 10ms to allow serial)
        readable, _, _ = select.select( [clientConnection, frConnection], [], [], 0.001) 
        for sock in readable:
            receivedData = True
            data = sock.recv(1024).decode('utf-8')
        
        # Check if the serial connection sent something
        if mcuSerial.in_waiting > 0:
            receivedData = True
            data = mcuSerial.readline().decode('utf-8')
        
        # If we got any data, then send it
        if receivedData == True:
            
            print("Received: " + data)

            id = data[0:3]

            if id == "CLI":
                clientConnection.send(data[4:].encode('utf-8'))
            elif id == "FAC":
                frConnection.send(data[4:].encode('utf-8'))
            elif id == "MCU": # MCU:notification,red,wrweufhsdeihuhf
                mcuSerial.write(data[4:].encode('utf-8'))
            else:
                print("Received data with invalid ID: " + data)


except Exception as e:
    print("Connection was terminated by an error: " + repr(e))

finally:
    # Close all the connections and ports for cleanup
    mcuSerial.close()
    clientSocket.close()
    facialRecognitionSocket.close()