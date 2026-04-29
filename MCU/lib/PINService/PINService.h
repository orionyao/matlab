#include <Arduino.h>
using namespace std;

class PINService{

    private:
        String          PINcode;        // The encrypted PIN that is stored
        const String    PIN_filename;   // The name of the file that stores the PIN

        String  Encrypt(char pin[4]);   // Translates the PIN into an encrypted message. Avoids allowing any knowledge of how to decrypt any data.
    
    public:
        PINService();

        bool    CheckPIN(char attempt[4]);  // Checks if a PIN is correct
        // ^NOTE: Originally there was a pointer to the attempts, I don't think this is good practice to do this locally
        void    UpdatePIN(char newPIN[4]);  // Updates the PIN

};