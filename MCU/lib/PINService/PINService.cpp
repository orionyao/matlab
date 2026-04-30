#include "PINService.h"
#include <arduino.h>

using namespace std;

// Constructor for the PINService class.
// Initializes the PIN filename and sets a default PIN ('1234') by encrypting it.
PINService::PINService() : PIN_filename("pin.txt") {
    char defaultPIN[4] = {'1','2','3','4'};  // Default PIN as a character array
    PINcode = Encrypt(defaultPIN);  // Encrypt and store the default PIN
}

// Encrypts a 4-character PIN into a String hash using a simple hashing algorithm.
// Uses a polynomial rolling hash with base 31 and initial value 7.
String PINService::Encrypt(char pin[4]) {
    int hash = 7;  // Initial hash value

    for (int i = 0; i < 4; i++) {
        hash = hash * 31 + pin[i];  // Update hash with each character
    }

    return String(hash);  // Convert hash to Arduino String and return
}

// Checks if the provided PIN attempt matches the stored PIN.
// Encrypts the attempt and compares it to the stored encrypted PIN.
bool PINService::CheckPIN(char attempt[4]) {
    String attemptHash = Encrypt(attempt);  // Encrypt the attempt

    return (attemptHash == PINcode);  // Return true if hashes match
}

// Updates the stored PIN with a new one.
// Encrypts the new PIN and stores the result.
void PINService::UpdatePIN(char newPIN[4]) {
    PINcode = Encrypt(newPIN);  // Encrypt and update the PIN
}

/*#include "PINService.h"
#include <arduino.h>
#include <EEPROM.h>

using namespace std;

// Constructor for the PINService class.
// Initializes the PIN filename and sets a default PIN ('1234') by encrypting it.
PINService::PINService() : PIN_filename("pin.txt") {
    PINHash = LoadPIN(); // Load the stored PIN hash from EEPROM
    if (PINHash.length() == 0) {
        char defaultPIN[4] = { '1', '2', '3', '4' }; // Default PIN
        PINHash = Encrypt(defaultPIN);  // Encrypt the default PIN
        SavePIN(PINHash);
    }
}

// Encrypts a 4-character PIN into a String hash using a simple hashing algorithm.
// Uses a polynomial rolling hash with base 31 and initial value 7.
String PINService::Encrypt(char pin[4]) {
    int hash = 7;  // Initial hash value

    for (int i = 0; i < 4; i++) {
        hash = hash * 31 + pin[i];  // Update hash with each character
    }

    return String(hash);  // Convert hash to Arduino String and return
}

void PINService::SavePIN(String hash) {
    for(int i = 0; i < hash.length(); i++){
        EEPROM.write(i, hash[i]); // Print the hash to the serial monitor for debugging
    }
    EEPROM.write(hash.length(), '\0'); // Null-terminate the string in EEPROM
    
}
String PINService::LoadPIN(){
    String storedHash = "";
    char ch;
    int i = 0;
    while (true) {
        ch = EEPROM.read(i);
        if (ch == '\0') break; // Stop reading at null terminator
        storedHash += ch;
        i++; // Append character to the stored hash string
    }
    return storedHash;
}
// Checks if the provided PIN attempt matches the stored PIN.
// Encrypts the attempt and compares it to the stored encrypted PIN.
bool PINService::CheckPIN(char attempt[4]) {
    String attemptHash = Encrypt(attempt);  // Encrypt the attempt

    return (attemptHash == PINcode);  // Return true if hashes match
}

// Updates the stored PIN with a new one.
// Encrypts the new PIN and stores the result.
void PINService::UpdatePIN(char newPIN[4]) {
    PINHash = Encrypt(newPIN);  // Encrypt and update the PIN
    SavePIN(PINHash);
}
*/