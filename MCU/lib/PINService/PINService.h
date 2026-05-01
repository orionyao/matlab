#include <Arduino.h>
using namespace std;

class PINService{

    private:
        String          PINcode;        // The encrypted PIN that is stored
        const String    PIN_filename;   // The name of the file that stores the PIN
        String          PINHash;        // The encrypted PIN that is stored in the file
           // Translates the PIN into an encrypted message. Avoids allowing any knowledge of how to decrypt any data.
    
    public:
        PINService();

        String  Encrypt(char pin[4]);
        bool    CheckPIN(char attempt[4]);  // Checks if a PIN is correct
        void    SavePIN(String hash);       // Saves the encrypted PIN to a file
        void    UpdatePIN(char newPIN[4]);  // Updates the PIN
        String  LoadPIN();                  // Loads the encrypted PIN from a file

};