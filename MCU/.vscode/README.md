This repository is for the **ELE226 Burgular Alarm System** made by **Group 1**, 2026.

# 1. Components

### Client: 
The client allows user(s) to interface with the alarm system controlled by the MCU. This is written in a **MATLAB app**.

It can:

* load into the system by entering the PIN as well as allowing a new PIN to be entered;

* view status of sensors;

* receive notifications from the system;

* disable the alarm;

* adjust the UI colour and text size for accessibility.


### Facial Recognition:
The facial recognition module enables image recognition using a provided machine learning algorithm using **MATLAB**. 

It is treated as a sensor and polled by the MCU to determine if it has identified a face it does not recognise or not. If it detects an intruder then it will record the session for a short period which can be accessed by the client.


### MCU:
The MCU (Micro Controller Unit) is the controller for the system. It's function is to attempt to contain all logic of the system locally and retain as much control as possible.

It can:

* poll all sensors and send information to the Client;

* stores information about the PIN and encrypts it;

* communicates to client(s) as required;

* actuate locks and buzzers;

* send notifications to the Client;

* poll the Facial Recognition.


# 2. How to use

### 1. Install the required software
In order to use the directory, you must have the following software included on your computer:

* Visual Studio Code ([install](https://code.visualstudio.com))

* MATLAB ([install](https://uk.mathworks.com/products/matlab.html))

* Git ([install](https://git-scm.com/install/windows))

Follow their respective installation instructions to install the software on the computer.

With **Visual Studio Code** installed, please install the **PlatformIO** in the **Extensions** tab. 

### 2. Clone the repository

In **Visual Studio Code**, open a **New Terminal** (Ctrl+Shift+` by default) and run the following command in the terminal:

```bash
git clone https://github.com/NeocronCat/ELE226-Group-1-Burglar-Alarm-System.git
```

Sign into your GitHub account by following the instructions. Once successful, you should find the 3 folders and the readme.

### 3. Running the MCU Software
Prepare the MCU and connect the USB cable to its port.

Then, Select **File** > **Open Folder** and open specifically the **MCU** tab. Navigate to the **PlatformIO** extension and wait for it to finish processing. It should eventually show a series of options.

In the bottom bar, select **Upload** (or the Tick icon) to upload the file to the MCU. If the build is successful, then it should automatically be running the MCU script and verifies that the connection works correctly.

### 4. Running the Client Software
tbc

### 5. Ensure you are on the latest version throughout
Always press the recurring arrows in the bottom left of Visual Studio Code to sync to the latest version of the repository. Alternatively, run the command in the terminal (if you are logged in):

```bash
git pull
```