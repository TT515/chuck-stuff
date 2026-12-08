//-----------------------------------------------------------------------------
// name: chuckmas+.ck
// desc: A platform for sharing love & appreciation, built with ChucK
// 
// author: Tao-Tao He
// date: Dec. 7, 2026
//-----------------------------------------------------------------------------

@import "chodash"; // GOAT

FileIO helloIO; // needed
WvOut helloWAV; // needed for exporting .wav files

GWindow.fullscreen(); // full screen
GG.camera().orthographic(); // 2d scene, set camera to orthographic

// global variables
global string roomName; // room name
global Event a; // wait for user to enter room name
global Event b; // triggered when it's time to play piano
global Event c; // triggered by person closing gift
global Event d; // triggered by person exiting recording page
global Event e; // triggered by person opening a loaded gift
global Event f; // triggered by person exiting viewing a gift
global Event g; // triggered by person opening a gift card
global Event h; // triggered by person opening recording GUI of a gift
global Event i; // triggered by person opening a gift audio
global Event j; // triggered by person editing an empty gift
1 => global int inProg; // whether there is an event in progress
0 => global int stop; // track if the user hits stop
0 => global int isRecording; // track if the user is recording
0 => global int tempFull; // track if the LiSa temp object has anything stored
0 => global int submit; // tracks if the user submitted their changes
0 => global int visTime; // For visualizer
0 => global int yesPiano; // keep playing?
gift @ curGift; // tracks which gift was selected (probably most important line of entire script)
LiSa temp() => dac; // Interface for recording (also very important)
LiSa bgm("assets/bgm.wav") => dac; // background music
20::second => temp.duration => dur tempDur; // track temp's duration

// Visualizer stuff; from Sndpeek-minimal.ck
// window size
1024 => int WINDOW_SIZE;
// y position of waveform
0 => float WAVEFORM_Y;
// width of waveform and spectrum display
7.6 => float DISPLAY_WIDTH;

// waveform renderer
GGen sndpeek;
GLines waveform --> sndpeek; waveform.width(.01); waveform.posZ(3);
// translate up
waveform.posY(WAVEFORM_Y);
// Box containing waveform
GPlane sndpeekBox --> sndpeek;
sndpeekBox.scaY(3.6);
sndpeekBox.scaX(DISPLAY_WIDTH);
sndpeekBox.posZ(1.4);
sndpeekBox.color(@(0,0,0));
// Box containing live waveform
GPlane sndpeekLiveBox;
sndpeekLiveBox.scaY(3.6);
sndpeekLiveBox.scaX(DISPLAY_WIDTH);
sndpeekLiveBox.posZ(1.5);
sndpeekLiveBox.color(@(0.1,0,0));

Flip accum => blackhole;
PoleZero dcbloke => FFT fft => blackhole;
// set DC blocker
.95 => dcbloke.blockZero;
// set size of flip
WINDOW_SIZE => accum.size;
// set window type and size
Windowing.hann(WINDOW_SIZE) => fft.window;
// set FFT size (will automatically zero pad)
WINDOW_SIZE*2 => fft.size;
// get a reference for our window for visual tapering of the waveform
Windowing.hann(WINDOW_SIZE) @=> float window[];

// sample array
float samples[0];
// FFT response
complex response[0];
vec2 positions[WINDOW_SIZE];

// map audio buffer to 3D positions (from sndpeek.ck)
fun void map2waveform( float in[], vec2 out[] )
{
    if( in.size() != out.size() )
    {
        <<< "size mismatch in map2waveform()", "" >>>;
        return;
    }
    
    // mapping to xyz coordinate
    DISPLAY_WIDTH => float width;
    for (int i; i < in.size(); i++)
    {
        // space evenly in X
        -width/2 + width/WINDOW_SIZE*i => out[i].x;
        // map y, using window function to taper the ends
        in[i] * 2 * window[i] => out[i].y;
    }
}

// do audio stuff
fun void doAudio()
{
    while( true )
    {
        // upchuck to process accum
        accum.upchuck();
        // get the last window size samples (waveform)
        accum.output( samples );
        // upchuck to take FFT, get magnitude response
        fft.upchuck();
        // get spectrum (as complex values)
        fft.spectrum( response );
        // jump by samples
        WINDOW_SIZE::samp/2 => now;
    }
}

// graphics render loop
fun sndpeekLoop()
{
    while( true )
    {
        // next graphics frame
        GG.nextFrame() => now;
        // map to interleaved format
        map2waveform( samples, positions );
        // set the mesh position
        waveform.positions( positions ); // chugl
    }
}

// Add piano functions (NEW)
// copy-pasted & modified from piano.ck (my first chuck code)

// Copy-pasted from cheatsheet and modified
// returns true if mouse is hovering over the plane
// this is for keyboard as "thing"
fun int isHovered(GGen thing, vec3 mouse_pos) {
    thing.scaWorld() => vec3 worldScale;  // get dimensions
    0.9 => float halfWidth; // width of keyboard
    0.5 => float halfHeight; // height of keyboard
    thing.posWorld() => vec3 worldPos;   // get position

    if (
    mouse_pos.x > worldPos.x - halfWidth 
    && 
    mouse_pos.x < worldPos.x + halfWidth 
    && 
    mouse_pos.y > worldPos.y - halfHeight 
    && 
    mouse_pos.y < worldPos.y + halfHeight
    ) {
    return true;
    }
    return false;
}

public class key extends GCube // defining each key
{
    // Define member variables
    int pitch; // midi pitch
    int keyColor; // color==0 means white, ==1 means black

    // same detecting mouse location function, but inside the class
    fun int isHovered(vec3 mouse_pos) {
        this.scaWorld() => vec3 worldScale;  // get dimensions
        worldScale.x / 2.0 => float halfWidth;
        worldScale.y / 2.0 => float halfHeight;
        this.posWorld() => vec3 worldPos;   // get position

        if (
        mouse_pos.x > worldPos.x - halfWidth 
        && 
        mouse_pos.x < worldPos.x + halfWidth 
        && 
        mouse_pos.y > worldPos.y - halfHeight 
        && 
        mouse_pos.y < worldPos.y + halfHeight
        ) {
        return true;
        }
        return false;
    }

    // Chuck input values onto member variables to initialize key's pitch, color, and position
    fun key(int arg1, float arg2, float arg3, int arg4)
    {
        arg1 => this.pitch;
        arg2 => this.posX;
        arg3 => this.posY;
        arg4 => this.keyColor;

        if( keyColor != 0 ) { // if the key is black
            this.scaY(0.6); // make the key shorter on y axis
            this.scaX(0.1); // make the key shorter on x axis
            Color.BLACK => this.color; // make the color black
            0.2 + this.posY() => this.posY; // shift the key on Y axis
            0.1 => this.posZ; // lift the key on Z axis
        }
        else // if key is white
        {
            this.scaY(1.0);
            this.scaX(0.16);
            Color.WHITE => this.color;
            0 => this.posZ;
        }
    }

    fun int sound(vec3 mouse_pos) // Detects if the mouse is on the key; if so, play the note
    {
        Rhodey piano => dac;
        Std.mtof(this.pitch) => piano.freq; // maps input midi pitch to matching frequency
        0.5 => piano.gain;

        if(isHovered(mouse_pos))
        {
            0.5 => piano.noteOn;

            // change color
            this.color(@(0.6,0,0.6));

            0.5::second => now;

            // change color back
            if (this.keyColor != 0)
            {
                Color.BLACK => this.color;
            }
            else
            {
                Color.WHITE => this.color;
            }
            0.5 => piano.noteOff;
            return 1; // Returns 1 inidicating the note has been played (0 if not)
        }
        else
        {
            return 0;
        }
    }
}

public class keyboard extends GGen
{
    key keys[13]; // an array to store the keys
    
    fun keyboard(int oct)
    {   
        0.0 => float arg1;
        0.0 => float arg2;
        
        // Make the keys; put black keys in the front of the array since black key areas also have white keys
        key C4(60+12*oct, -0.7+arg1, arg2, 0) @=> keys[5];
        key Cs4(61+12*oct, -0.6+arg1, arg2, 1) @=> keys[0];
        key D4(62+12*oct, -0.5+arg1, arg2, 0) @=> keys[6];
        key Ds4(63+12*oct, -0.4+arg1, arg2, 1) @=> keys[1];
        key E4(64+12*oct, -0.3+arg1, arg2, 0) @=> keys[7];
        key F4(65+12*oct, -0.1+arg1, arg2, 0) @=> keys[8];
        key Fs4(66+12*oct, 0.0+arg1, arg2, 1) @=> keys[2];
        key G4(67+12*oct, 0.1+arg1, arg2, 0) @=> keys[9];
        key Af4(68+12*oct, 0.2+arg1, arg2, 1) @=> keys[3];
        key A4(69+12*oct, 0.3+arg1, arg2, 0) @=> keys[10];
        key Bf4(70+12*oct, 0.4+arg1, arg2, 1) @=> keys[4];
        key B4(71+12*oct, 0.5+arg1, arg2, 0) @=> keys[11];
        key C5(72+12*oct, 0.7+arg1, arg2, 0) @=> keys[12];

        for(key kk : keys)
        {
            kk --> this; // Connect each key to the keyboard object
        }
    }
    
    fun void play(vec3 mouse_pos) // plays the key that the mouse is on
    {   
        0 => int done; // iterate over all the keys until playing the sound is "done"
        for(0=>int i; i<13; i++)
        {
            if(done==0){
                keys[i].sound(mouse_pos) => done;
            }
            else {
                999 => i; // break loop once done
            }
        }
    }
}

// End piano classes

// giftContent class: what each gift contains
class giftContent
{
    string message;
    LiSa @ recording;

    fun giftContent() {return;}
    fun giftContent(string msg) {msg => this.message;}
    fun giftContent(string msg, LiSa recording) {msg => this.message; recording @=> this.recording;}

    fun updateMessage(string msg) {msg => this.message;}
    fun string getMessage() {return this.message;}
    fun updateRecording(LiSa recording) {recording => this.recording;}
    fun LiSa getRecording() {return this.recording;}
}

// 400-line class alert
// Gift class: each gift has a state: empty, in-progress, filled
class gift extends Button 
{
    int giftID; // track gift
    string state; // empty, in-progress, or filled; 
    // bug: cannot wrap gift for "Empty", they can never open it (too bad)
    string sender; // who sent the gift?
    giftContent content; // What the gift contains
    0 => int hasRecording;
    200::ms => dur lisaDur; // How long
    0 => int visType; // which visualizer is wrapped in the gift?
    1.1 => float xxxx; // temporary giftPos params
    1.1 => float yyyy;
    1.1 => float zzzz;
    @(0,0,0) => vec3 giftPos; // the location of the gift
    0 => int giftType; // what the gift looks like
    1.0 => float giftScale; // how big the gift is
    0 => int unwrapped; // has it been unwrapped?

    // Paths to stuff
    string repoFull; // The directory that stores the gift's information
    string messagePath;
    string senderPath;
    string reciptentPath;
    string recordingPath;
    string durPath;

    // Gift's appearance
    GPlane bubble --> this; // contains text
    GText status --> this;
    bubble.scaY(0.3);
    bubble.color(@(0.1,0.1,0.1));
    bubble.alpha(0.7);
    status.sca(0.25);
    status.font("./assets/Venite.ttf");
    status.color(@(0.6,1,1));

    fun gift(int id) // Load a directory (pre-wrapped gift) into a gift
    {
        id => this.giftID; // slap the folder name onto the giftID
        // Paths to target files
        me.dir() + "rooms/" + roomName + "/" + Std.itoa(id) + "/" => this.repoFull;
        this.repoFull + "message.txt" => this.messagePath;
        this.repoFull + "sender.txt" => this.senderPath;
        this.repoFull + "reciptent.txt" => this.reciptentPath;
        this.repoFull + "recording.wav" => this.recordingPath;
        this.repoFull + "lisaDur.txt" => this.durPath;

        // See if the directory exists
        helloIO.open(messagePath, FileIO.READ);
        if (!helloIO.good()) // directory doesn't exist, just make an empty gift
        {
            "Empty" => this.state;
            status.text(this.state);
            this.sca(0.8);
            this.posZ(1.1);
        }
        else
        {
            // Pass file contents into gift (modified from read-line.ck)
            helloIO.open(messagePath, FileIO.READ);
            // ensure it's ok
            if( !helloIO.good() )
            {
                cherr <= "can't open file: " <= messagePath <= " for reading..."
                    <= IO.newline();
                me.exit();
            }
            helloIO.readLine() => string wrappedMessage;

            helloIO.open(reciptentPath, FileIO.READ);
            // ensure it's ok
            if( !helloIO.good() )
            {
                cherr <= "can't open file: " <= reciptentPath <= " for reading..."
                    <= IO.newline();
                me.exit();
            }
            helloIO.readLine() => this.state;

            helloIO.open(senderPath, FileIO.READ);
            // ensure it's ok
            if( !helloIO.good() )
            {
                cherr <= "can't open file: " <= senderPath <= " for reading..."
                    <= IO.newline();
                me.exit();
            }
            helloIO.readLine() => this.sender;

            status.text(this.state);
            this.sca(0.8);
            this.posZ(1.1);

            helloIO.open(recordingPath, FileIO.READ);
            // ensure it's ok
            if( helloIO.good() ) // the gift contains a recording
            {
                1 => hasRecording;
                LiSa wrappedRec(recordingPath);
                giftContent wrappedContent(wrappedMessage, wrappedRec) @=> this.content;

                // Pass duration of recording into this.lisaDur
                helloIO.open(durPath, FileIO.READ);
                // ensure it's ok
                if( !helloIO.good() )
                {
                    cherr <= "can't open file: " <= durPath <= " for reading..."
                        <= IO.newline();
                    me.exit();
                }
                helloIO.readInt(IO.FLOAT32)::ms => this.lisaDur;
            }
            else
            {
                giftContent wrappedContent(wrappedMessage) @=> this.content;
            }
        }
    }

    fun updateContent(giftContent content) {content @=> this.content;}

    fun giftContent getContent() {return this.content;}

    fun updateMessage(string message) 
    {
        this.content.getRecording() @=> LiSa recording;
        giftContent hi(message, recording); 
        hi @=> this.content;
    }

    fun updateRecording(LiSa recording) 
    {
        this.content.getMessage() @=> string message;
        giftContent hi(message, recording); 
        hi @=> this.content;
    }

    fun updateStatus(string state) {state @=> this.state; this.status.text(state);}

    fun string getStatus() {return this.status.text();}

    fun updateSender(string sender) {sender @=> this.sender;}

    fun string getSender() {return this.sender;}

    fun int recordingExists() {return this.hasRecording;}

    // Function for editing gift
    fun void editGift()
    {
        giftGUI --> GG.scene();
        10::ms => now;

        // Edit audioButton depending on if there is an existing recording
        if (this.getContent().getRecording() != null) { audioButton.placeholder("Edit audiovisual gift."); }
        else {audioButton.placeholder("Leave an audiovisual gift.");}

        c => now; // Wait for either Wrap or Abandon to be clicked

        if (submit == 1) // Then update gift to new status; AND fill the folder for the gift
        {
            // Old: update the gift object itself
            giftContent content(giftText.text());
            this.updateSender(senderText.text());
            this.updateStatus(reciptentText.text());
            this.updateContent(content);
            if( tempFull != 0 ) 
            { 
                this.updateRecording(temp); 
                tempDur => this.lisaDur;
                // 0 => tempFull;
            }

            <<<messagePath>>>;
            // New: update the files
            helloIO.open(messagePath, FileIO.WRITE | FileIO.ASCII);
            helloIO.write(giftText.text());
            helloIO.open(senderPath, FileIO.WRITE | FileIO.ASCII);
            helloIO.write(senderText.text());
            helloIO.open(reciptentPath, FileIO.WRITE | FileIO.ASCII);
            helloIO.write(reciptentText.text());

            if( tempFull != 0 ) 
            { 
                spork ~writeWAV(temp, tempDur, this.recordingPath);
                helloIO.open(durPath, FileIO.WRITE | FileIO.ASCII);
                helloIO.write(tempDur / ms);
                0 => tempFull;
            }
        }
        else // clean out recording; rest will take care of itself
        {
            0 => this.hasRecording;
            null @=> temp;
            audioButton.placeholder("Leave an audiovisual gift.");
        }
        giftGUI --< GG.scene();
        // Reset TextFields
        giftText.text("");
        senderText.text("");
        reciptentText.text("");
    }

    // Function for opening a gift
    fun void openGift()
    {
        title.text(giftTitle(this));

        if (this.recordingExists() == 0) 
        {
            openGiftAudio.sca(0);
            openGiftCard.posY(0);
        }
        else 
        {
            openGiftAudio.sca(1);
            openGiftCard.posY(0.5);
        }
        openGUI --> GG.scene();
        1 => inProg;
        10::ms => now;
        f => now;
        0 => inProg;
        openGUI --< GG.scene();
    }

    // Function for opening gift card
    fun void openGiftLetter()
    {
        GText gm;
        gm.font("./assets/bakery.ttf");
        gm.text(giftMessage(this));
        gm --> GG.scene();
        gm.posZ(2);
        gm.color(@(1,1,1));
        gm.maxWidth(9.0);
        giftMessage(this).length() $ float => float ch;
        Math.max(0.0, (1.0 - 150.0 / ch)) => float shrinkFactor;
        gm.size(0.6 * (1.0 - shrinkFactor));
        gm.spacing(1.0 - shrinkFactor);
        GPlane black;
        black.sca(100).posZ(1.5);
        black.color(@(0,0,0));
        black --> GG.scene();
        title.sca(0);
        
        // Last 10 seconds
        10::second => now;

        gm --< GG.scene();
        black --< GG.scene();
        title.sca(0.35);

        return;
    }

    // Function for opening gift audio
    fun void openGiftAudioFun()
    {
        GPlane black2;
        black2.sca(100).posZ(1.5);
        black2.color(@(0,0,0));
        black2 --> GG.scene();
        1 => visTime;

        // Play the stored audio
        this.content.getRecording() @=> LiSa toPlay;
        toPlay => dac;
        spork ~visualize(toPlay, this.visType);
        100::ms => bgm.rampDown;
        0::ms => toPlay.playPos;
        100::ms => toPlay.rampUp;
        this.lisaDur - 200::ms => now;
        100::ms => toPlay.rampDown;
        1::second => now;
        0 => visTime;
        100::ms => bgm.rampUp;

        black2 --< GG.scene();

        return;
    }

    // Function for recording an audio message
    fun void editRecord()
    {
        // Change GUIs
        giftGUI --< GG.scene(); 
        recordGUI --> GG.scene();
        0 => isRecording;

        if (this.hasRecording == 0)
        {
            saveBoxIn.color(@(0,0.1,0));
            discardBoxIn.scaZ(0.09);
            saveBoxIn.scaZ(0.09);
            stopText.text("STOP");
            stopBoxIn.color(@(0.1,0,0));
            recordText.text("RECORD");
        }
        else
        {
            recordText.text("PLAY");
            stopText.text("RE-DO");
            1 => stop;
            saveBoxIn.color(@(0,0.6,0));
        }

        10::ms => now;
        // visualize sound input
        1 => visTime;
        spork ~ visualize(adc, this.visType);
        
        d => now; // Wait for either Save or Discard to be clicked
        0 => visTime; // stop visualizing

        if (submit == 1 && stop == 1) // Then update gift to new status
        {
            this.updateRecording(temp); // gotta get the temp LiSa object here somehow
            audioButton.placeholder("Edit audiovisual gift.");
            1 => this.hasRecording;
            100::ms => temp.rampDown;
        }
        else
        {
            saveBoxIn.color(@(0,0.1,0)); // reset save button color
            // saveText.color(@(1,1,1));
            discardBoxIn.scaZ(0.09);
            saveBoxIn.scaZ(0.09);
            stopText.text("STOP");
            stopBoxIn.color(@(0.1,0,0));
            recordText.text("RECORD");
            audioButton.placeholder("Leave an audiovisual gift.");
            3 => stop;
            countdown.sca(0);
            0 => tempFull;
            if (temp != null) 
            {
                100::ms => temp.rampDown;
                null @=> temp;
            }
            0 => this.hasRecording;
        }
        recordGUI --< GG.scene();
        0 => yesPiano; // in case piano is there, get rid of it
        giftGUI --> GG.scene(); 
        300::ms => bgm.rampUp;
        1::second => now;
        0 => isRecording;
        0 => stop;
    }
}

// NEW initialize gifts
gift gift1;
gift gift2;
gift gift3;
gift gift4;
gift gift5;

// just get my image into the background...
// With help from Alex
me.dir() + "assets/chuckmas.png" => string BG_PATH;
TextureLoadDesc load_desc;
true => load_desc.flip_y;
true => load_desc.gen_mips;
Texture.load(
    BG_PATH, load_desc
) @=> Texture tree;

FlatMaterial sprite_material;
sprite_material.colorMap(tree); // texture
GMesh sprite(new PlaneGeometry, sprite_material) --> GG.scene();
sprite.sca(6.6);
sprite.posZ(-20);

// GGens (cry)
// Let the user enter room name first
GGen enterPage --> GG.scene();
GCube firstBox --> enterPage;
firstBox.color(@(0,0.1,0));
firstBox.sca(25).scaZ(0.012).posZ(-0.02);
TextField firstTF(3) --> enterPage;
firstTF.pos(@(-1.5,0.0,0.5));
firstTF.placeholder("Enter room name").showBox(true);
firstTF.font("./assets/Venite.ttf");
firstTF.color(@(0,1,0)).boxColor(@(0.3,0,0));
firstTF.sca(1.2);
enterPage.posZ(4);

// Instructions NEW changed to control entering / exiting rooms
Button roomExit --> GG.scene();
GText instruct --> roomExit;
roomExit.posY(3.0);
// instruct.text("Fill a gift, or open yours!");
instruct.text("Room: " + roomName);
instruct.sca(0.4);
instruct.color(@(0,0,0));
instruct.font("./assets/bakery.ttf");

// The keyboard
GGen keyScene; // the keyboard interface
GGen actualKeys; // stores just the keys
GCube keyBox --> keyScene;
keyBox.color(@(0,0.1,0));
keyBox.sca(25).scaZ(0.012).posZ(0.6);
keyboard keys(-1) --> actualKeys; 
keys.pos(@(-1.4,0,2));
keyboard keys2(0) --> actualKeys; 
keys2.pos(@(0,0,2));
keyboard keys3(1) --> actualKeys; 
keys3.pos(@(1.4,0,2));
Button labubu --> keyScene;
GCube leave --> labubu;
leave.color(@(0.6,0.6,0.6));
labubu.pos(@(0,-2,1.1));
leave.scaY(0.2);
GText leaveText --> keyScene;
leaveText.pos(@(0,-2,2.2));
leaveText.sca(0.2);
leaveText.color(@(0,0,0));
leaveText.text("Leave");
leaveText.font("./assets/Venite.ttf");
// Put keyScene on GG.scene but scale to 0 for now
keyScene --> GG.scene();
keyScene.pos(@(0,0,1));
keyScene.sca(0);
actualKeys --> GG.scene();
actualKeys.pos(@(0,0,1));
actualKeys.sca(0);

// Hidden trigger to opening piano
Button bench --> GG.scene();
bench.pos(@(-2.8,-0.6,0.2));
GCube balulu --> bench;
balulu.alpha(0);
balulu.scaZ(0.01);

// GUI for wrapping a gift
GGen giftGUI;
// TextFields for the sender to enter
TextField senderText(5.0) --> giftGUI;
senderText.placeholder("Who is sending the gift?").showBox(true).pos(-2.5,0,0);
senderText.posY(1.5);
senderText.font("./assets/Venite.ttf");
senderText.color(@(0,1,0)).boxColor(@(0.3,0,0));
TextField reciptentText(5.0) --> giftGUI;
reciptentText.placeholder("Who is receiving the gift?").showBox(true).pos(-2.5,0,0);
reciptentText.posY(0.75);
reciptentText.font("./assets/Venite.ttf");
reciptentText.color(@(0,1,0)).boxColor(@(0.3,0,0));
TextField giftText(5.0) --> giftGUI;
giftText.placeholder("What do you want to say?").showBox(true).pos(-2.5,0,0);
giftText.posY(0.0);
giftText.font("./assets/Venite.ttf");
giftText.color(@(0,1,0)).boxColor(@(0.3,0,0));
// TextField for editing audio gift
Button ab --> giftGUI;
TextField audioButton(5.0) --> ab;
audioButton.placeholder("Leave an audiovisual gift.").showBox(true).pos(-2.5,0,0);
ab.posY(-0.75);
audioButton.font("./assets/Venite.ttf");
audioButton.color(@(0,1,0)).boxColor(@(0.3,0,0));
audioButton.displayOnly(1);
// Box, with additive synthesis, but i don't think these actually do anything
GCube box --> giftGUI;
box.color(@(0,0.1,0));
box.sca(25).scaZ(0.012).posZ(-0.01);
// Buttons to wrap / abandon gift
Button abandon --> giftGUI;
Button wrap --> giftGUI;
GCube cancelBox --> abandon;
GCube okBox --> wrap;
GText okay --> giftGUI;
GText canc --> giftGUI;
wrap.pos(@(1.4,-1.5,1.0011));
wrap.scaX(2.33);
wrap.scaY(0.36);
wrap.scaZ(0.1);
abandon.pos(@(-1.4,-1.5,1.0011));
abandon.scaX(2.33);
abandon.scaY(0.36);
abandon.scaZ(0.1);
okBox.color(@(0.6,0,0));
cancelBox.color(@(0.6,0,0));
okay.pos(@(1.4,-1.51,1.11));
okay.sca(0.24);
canc.pos(@(-1.4,-1.5,1.11));
canc.sca(0.24);
okay.color(@(0.2,0.5,0));
canc.color(@(1,0.2,1));
okay.text("Wrap Gift");
canc.text("ABANDON");
okay.font("./assets/Venite.ttf");
canc.font("./assets/World Conflict .ttf");
giftGUI.sca(1.5).posZ(1.2);

// Interface for recording
GGen recordGUI;
GCube box2 --> recordGUI;
box2.color(@(0.1,0.1,0.1));
box2.sca(25).scaZ(0.012).posZ(-0.01);
// Button to start & stop recording
Button recordButton --> recordGUI;
Button stopButton --> recordGUI;
GCube recordBox --> recordButton;
GCube stopBox --> stopButton;
GCube recordBoxIn --> recordButton;
GCube stopBoxIn --> stopButton;
GText recordText --> recordGUI;
GText stopText --> recordGUI;
recordButton.pos(@(-2.0,-1.5,1.0011));
recordButton.scaX(1.0);
recordButton.scaY(0.36);
recordButton.scaZ(0.1);
stopButton.pos(@(-0.8,-1.5,1.0011));
stopButton.scaX(1.0);
stopButton.scaY(0.36);
stopButton.scaZ(0.1);
recordBox.color(@(0,0.6,0));
stopBox.color(@(0.6,0,0));
recordBoxIn.color(@(0,0.6,0));
stopBoxIn.color(@(0.1,0,0));
recordBoxIn.scaY(0.95);
stopBoxIn.scaY(0.95);
recordBoxIn.scaX(0.98);
stopBoxIn.scaX(0.98);
recordBoxIn.scaZ(0.09);
stopBoxIn.scaZ(0.09);
recordBoxIn.posZ(1.01);
stopBoxIn.posZ(1.01);
recordText.pos(@(-2.0,-1.51,1.11));
recordText.sca(0.17);
stopText.pos(@(-0.8,-1.5,1.11));
stopText.sca(0.17);
recordText.color(@(1,1,1));
stopText.color(@(1,1,1));
recordText.text("RECORD");
stopText.text("STOP");
recordText.font("./assets/Venite.ttf");
stopText.font("./assets/Venite.ttf");
// Button to save or discard audio gift
Button saveButton --> recordGUI;
Button discardButton --> recordGUI;
GCube saveBox --> saveButton;
GCube discardBox --> discardButton;
GCube saveBoxIn --> saveButton;
GCube discardBoxIn --> discardButton;
GText saveText --> recordGUI;
GText discardText --> recordGUI;
saveButton.pos(@(2.0,-1.5,1.0011));
saveButton.scaX(1.0);
saveButton.scaY(0.36);
saveButton.scaZ(0.1);
discardButton.pos(@(0.8,-1.5,1.0011));
discardButton.scaX(1.0);
discardButton.scaY(0.36);
discardButton.scaZ(0.1);
saveBox.color(@(0,0.6,0));
discardBox.color(@(0.6,0,0));
saveBoxIn.color(@(0,0.1,0));
discardBoxIn.color(@(0.6,0,0));
saveBoxIn.scaY(0.95);
discardBoxIn.scaY(0.95);
saveBoxIn.scaX(0.98);
discardBoxIn.scaX(0.98);
saveBoxIn.scaZ(0.09);
discardBoxIn.scaZ(0.09);
saveBoxIn.posZ(1.01);
discardBoxIn.posZ(1.01);
saveText.pos(@(2.0,-1.51,1.11));
saveText.sca(0.17);
discardText.pos(@(0.8,-1.5,1.11));
discardText.sca(0.17);
saveText.color(@(1,1,1));
discardText.color(@(1,1,1));
saveText.text("SAVE");
discardText.text("DISCARD");
saveText.font("./assets/Venite.ttf");
discardText.font("./assets/Venite.ttf");
// NEW for piano vs recording memo
Button pianoButton --> recordGUI;
Button memoButton --> recordGUI;
GCube pianoCube --> pianoButton;
GCube memoCube --> memoButton;
GCube pianoCubeIn --> pianoButton;
GCube memoCubeIn --> memoButton;
GText pianoText --> recordGUI;
GText memoText --> recordGUI;
pianoButton.pos(@(1.0,1.5,1.0011));
pianoButton.scaX(1.8);
pianoButton.scaY(0.36);
pianoButton.scaZ(0.1);
memoButton.pos(@(-1.0,1.5,1.0011));
memoButton.scaX(1.8);
memoButton.scaY(0.36);
memoButton.scaZ(0.1);
pianoCube.color(@(0,0,0));
memoCube.color(@(0,0,0));
pianoCubeIn.color(@(0.1,0.1,0.1));
memoCubeIn.color(@(0.4,0.4,0.4));
pianoCubeIn.scaX(0.98);
pianoCubeIn.scaY(0.90);
memoCubeIn.scaX(0.98);
memoCubeIn.scaY(0.90);
pianoText.pos(@(1.0,1.5,1.11));
memoText.pos(@(-1.0,1.5,1.11));
pianoText.text("PIANO ON");
memoText.text("PIANO OFF");
pianoText.font("./assets/Venite.ttf");
memoText.font("./assets/Venite.ttf");
pianoText.color(@(1,1,1));
memoText.color(@(1,1,1));
pianoText.sca(0.17);
memoText.sca(0.17);
// Countdown
GText countdown --> GG.scene();
countdown.posZ(3.6);
countdown.sca(0);
countdown.color(@(0.8,0.8,0.8));
countdown.font("assets/Venite.ttf");
recordGUI.sca(1.5).posZ(1.4);

// Interface for choosing what to do after opening gift box
GGen openGUI;
// TextField for editing audio gift
Button openGiftCard --> openGUI;
TextField openGC(5.0) --> openGiftCard;
openGC.placeholder("Open the gift card.").showBox(true).pos(-2.5,0,0);
openGiftCard.posY(0.5);
openGC.font("./assets/Venite.ttf");
openGC.color(@(0,1,0)).boxColor(@(0.3,0,0));
openGC.displayOnly(1);
Button openGiftAudio --> openGUI;
TextField openGA(5.0) --> openGiftAudio;
openGA.placeholder("Open the gift audio.").showBox(true).pos(-2.5,0,0);
openGiftAudio.posY(-0.5);
openGA.font("./assets/Venite.ttf");
openGA.color(@(0,1,0)).boxColor(@(0.3,0,0));
openGA.displayOnly(1);
Button goBack --> openGUI;
TextField back(5.0) --> goBack;
back.placeholder("Back").showBox(true).pos(-2.5,0,0);
goBack.posY(-1.5);
back.font("./assets/Venite.ttf");
back.color(@(0,1,0)).boxColor(@(0.3,0,0));
back.displayOnly(1);
// Box again
GCube boxOpen --> openGUI;
boxOpen.color(@(0,0.1,0));
boxOpen.sca(25).scaZ(0.012).posZ(-0.01);
openGUI.sca(1.5).posZ(1.4);
// Gift Title
GText title --> openGUI;
title.color(@(1,1,1));
title.pos(@(0,1.5,1.6));
title.sca(0.35);
title.font("./assets/bakery.ttf");

// Helper functions

// For making .wav files; from rec.ck
fun writeWAV(LiSa tempp, dur howLong, string recordingPath)
{
    tempp =< dac;
    tempp => helloWAV => blackhole;
    recordingPath => helloWAV.wavFilename;
    0::ms => tempp.playPos;
    1 => tempp.play;
    howLong => now;
    0 => tempp.play;
    helloWAV.closeFile();
    tempp =< helloWAV;
}

// Message on letter
fun string giftMessage(gift currGift)
{
    currGift.getSender() => string sender;
    currGift.getStatus() => string reciptent;
    currGift.getContent().getMessage() => string message;

    "Dear " + reciptent + ", \n\n" + message + "\n\n" + "Yours,\n" + sender => string gm;
    return gm;
}

// Gift title
fun string giftTitle(gift currGift)
{
    currGift.getStatus() => string reciptent;

    "A Gift To The Very Special " + reciptent => string t;
    return t;
}

// Pick the visualizer
fun visualize(UGen toVis, int visType)
{
    if (visType == 0) {spork ~runSndpeek(toVis);}
    while(visTime == 1)
    {
        GG.nextFrame() => now;
    }
    10::ms => now;
    me.exit();
}

// Visualize the thing
fun runSndpeek(UGen toVis)
{
    sndpeek --> GG.scene();
    
    toVis => accum;
    toVis => dcbloke;

    spork ~ doAudio();
    spork ~ sndpeekLoop();

    while(visTime == 1)
    {
        if(isRecording == 1) {waveform.color(@(0.4,0,0));}
        if(isRecording == 0) {waveform.color(@(0,0.7,0));}
        GG.nextFrame() => now;
    }

    sndpeek --< GG.scene();
}

// Function for triggering the record button to run
fun triggerR()
{
    0 => int a;

    if (isRecording == 0)
    {
        // Transition to recording: countdown
        2 => isRecording;
        0 => stop;
        300::ms => bgm.rampDown;
        countdown.text("3");
        countdown.sca(2.5);
        1::second => now;
        if(stop == 0) {countdown.text("2"); <<<stop>>>; 1::second => now;} else {me.exit();}
        if(stop == 0) {countdown.text("1"); <<<stop>>>; 1::second => now;} else {me.exit();}
        countdown.sca(0);

        if(stop == 0)
        {
            adc => LiSa temp2() => dac; // Interface for recording
            20::second => temp2.duration;
            1 => temp2.record;
            
            1 => isRecording;
            10::ms => now;
            recordText.text("RECORDING");
            recordBoxIn.scaZ(0.09);
            recordBoxIn.color(@(0,0.6,0));
            stopBoxIn.color(@(0.6,0,0));

            while(a < 2000 && isRecording == 1)
            {
                a++;
                10::ms => now;
            }

            if (a == 2000) {triggerS();}

            0 => isRecording;
            0 => temp2.record;

            if (stop == 1)
            {
                temp2 @=> temp;
                1 => tempFull;
                a * 10::ms => tempDur;
                recordText.text("PLAY");
                saveBoxIn.color(@(0,0.6,0));
            }
        }
        else {return;}
    }
}

// Function for triggering the play button to run
fun playTemp()
{
    100::ms => bgm.rampDown;
    // Transition into playback mode
    sndpeekLiveBox --> GG.scene();

    recordText.text("PLAYING");
    temp => dac;
    0::ms => temp.playPos;
    100::ms => temp.rampUp;
    tempDur - 200::ms => now;
    if(tempFull == 1) {recordText.text("PLAY");}
    else {recordText.text("RECORD");}
    100::ms => temp.rampDown;

    // Transition back into mic capture mode
    sndpeekLiveBox --< GG.scene();
}

// Function for triggering the stop button to run
fun triggerS()
{
    if (isRecording == 1)
    {
        0 => isRecording;
        1 => stop;
        stopText.text("RE-DO");
        stopBoxIn.color(@(0.6,0,0));
    }
    else
    {
        0 => tempFull;
        countdown.sca(0);
        stopText.text("STOP");
        stopBoxIn.color(@(0.1,0,0));
        recordText.text("RECORD");
        saveBoxIn.color(@(0,0.1,0));
        3 => stop;
        1::second => now;
        0 => isRecording;
        0 => stop;
        if (temp != null) 
        {
            100::ms => temp.rampDown;
            null @=> temp;
        } // get rid of existing audio
    }
    sndpeekLiveBox --< GG.scene();
}

// Function to switch to piano mode (and back)
fun memoToPiano()
{
    1 => yesPiano;
    sndpeek.sca(0);
    100::ms => bgm.rampDown;
    actualKeys.sca(1);
    pianoCubeIn.color(@(0.4,0.4,0.4));
    memoCubeIn.color(@(0.1,0.1,0.1));
    while (yesPiano == 1)
    {
        GG.nextFrame() => now;
        // mouse position
        GG.camera().screenCoordToWorldPos(GWindow.mousePos(), 1) => vec3 mouse_pos; // get mouse world position

        // mouse buttons (pre-Chodash code)
        if(GWindow.mouseLeftDown() && isHovered(keys, mouse_pos)) 
        {
            spork ~keys.play(mouse_pos); // usually, when the mouse presses the key, it should sound
        }
        if(GWindow.mouseLeftDown() && isHovered(keys2, mouse_pos)) 
        {
            spork ~keys2.play(mouse_pos); // usually, when the mouse presses the key, it should sound
        }
        if(GWindow.mouseLeftDown() && isHovered(keys3, mouse_pos)) 
        {
            spork ~keys3.play(mouse_pos); // usually, when the mouse presses the key, it should sound
        }
    }
    actualKeys.sca(0);
    pianoCubeIn.color(@(0.1,0.1,0.1));
    memoCubeIn.color(@(0.4,0.4,0.4));
    sndpeek.sca(1);
}

// Exit room??
fun erm()
{
    instruct.text("Exit Room?");
}

// Stay in room
fun stayR()
{
    instruct.text("Room: " + roomName);
}

// Stop playing piano in lobby
fun stopPlay1()
{
    0 => yesPiano;
    100::ms => bgm.rampUp;
}

// Stop playing piano in recording GUI
fun stopPlay2()
{
    0 => yesPiano;
}

// spork functions

// Prompt user to enter room name before taking any action
fun entrance()
{
    enterPage.sca(1);
    firstTF.text("");
    a => now;

    firstTF.text() => roomName;
    0 => inProg;
    enterPage.sca(0);

    // Add gift tags to scene
    gift1 --< GG.scene();
    gift2 --< GG.scene();
    gift3 --< GG.scene();
    gift4 --< GG.scene();
    gift5 --< GG.scene();
    new gift(0) @=> gift1;
    new gift(1) @=> gift2;
    new gift(2) @=> gift3;
    new gift(3) @=> gift4;
    new gift(4) @=> gift5;
    gift1 --> GG.scene();
    gift2 --> GG.scene();
    gift3 --> GG.scene();
    gift4 --> GG.scene();
    gift5 --> GG.scene();
    gift1.pos(@(-1.5,-3.1,1.1));
    gift2.pos(@(-0.9,-2.4,1.1));
    gift3.pos(@(0.3,-2.05,1.1));
    gift4.pos(@(0.57,-2.9,1.1));
    gift5.pos(@(1.1,-3.1,1.1));

    // // Entrance interface
    gift1.onClick(new openGiftBox(gift1));
    gift2.onClick(new openGiftBox(gift2));
    gift3.onClick(new openGiftBox(gift3));
    gift4.onClick(new openGiftBox(gift4));
    gift5.onClick(new openGiftBox(gift5));
    // And scale commands, of course
    gift1.onHover(new ScaleCommand(gift1, 1.2));
    gift1.onLeave(new ScaleCommand(gift1, 1.0));
    gift2.onHover(new ScaleCommand(gift2, 1.2));
    gift2.onLeave(new ScaleCommand(gift2, 1.0));
    gift3.onHover(new ScaleCommand(gift3, 1.2));
    gift3.onLeave(new ScaleCommand(gift3, 1.0));
    gift4.onHover(new ScaleCommand(gift4, 1.2));
    gift4.onLeave(new ScaleCommand(gift4, 1.0));
    gift5.onHover(new ScaleCommand(gift5, 1.2));
    gift5.onLeave(new ScaleCommand(gift5, 1.0));

    instruct.text("Room: " + roomName);
}

fun playMusic() // play background music
{
    while(true)
    {
        1000::ms => bgm.rampUp;
        bgm.duration() - 2000::ms => now;
        1000::ms => bgm.rampDown;
    }
}

// When piano interface is open
fun pianoTime()
{
    while(true)
    {
        b => now;

        100::ms => bgm.rampDown;

        keyScene.sca(1);
        actualKeys.sca(1);
        1 => yesPiano;
        while(yesPiano == 1)
        {
            GG.nextFrame() => now;
            // mouse position
            GG.camera().screenCoordToWorldPos(GWindow.mousePos(), 1) => vec3 mouse_pos; // get mouse world position

            // mouse buttons (pre-Chodash code)
            if(GWindow.mouseLeftDown() && isHovered(keys, mouse_pos)) 
            {
                spork ~keys.play(mouse_pos); // usually, when the mouse presses the key, it should sound
            }
            if(GWindow.mouseLeftDown() && isHovered(keys2, mouse_pos)) 
            {
                spork ~keys2.play(mouse_pos); // usually, when the mouse presses the key, it should sound
            }
            if(GWindow.mouseLeftDown() && isHovered(keys3, mouse_pos)) 
            {
                spork ~keys3.play(mouse_pos); // usually, when the mouse presses the key, it should sound
            }
        }
        keyScene.sca(0);
        actualKeys.sca(0);
        GG.unregisterShred(); // this was a cool find
    }
}

// Wait for event g to open gift card
fun waitToOpenCard()
{
    while(true)
    {
        g => now;
        curGift.openGiftLetter();
        10::second => now;
    }
}

// Wait for event h to open recording GUI
fun waitToOpenRecGUI()
{
    while(true)
    {
        h => now;
        curGift.editRecord();
        100::ms => now;
    }
}

// Wait for event i to open gift audio
fun waitToOpenAudio()
{
    while(true)
    {
        i => now;
        curGift.openGiftAudioFun();
        100::ms => now;
    }
}

// Wait for event j to edit empty gift
fun waitToEditGift()
{
    while(true)
    {
        j => now;
        curGift.editGift();
        100::ms => now;
    }
}

// Wait for event e to open gift
fun waitToOpenGift()
{
    while(true)
    {
        e => now;
        curGift.openGift();
        100::ms => now;
    }
}

spork ~entrance();
spork ~playMusic();
spork ~pianoTime();
spork ~waitToOpenCard();
spork ~waitToOpenAudio();
spork ~waitToOpenRecGUI();
spork ~waitToEditGift();
spork ~waitToOpenGift();

// CHODASH: 

// When the user enters a room name
class triggerA extends Chommand
{
    fun void run()
    {
        a.broadcast();
    }
}

// When the user opens the piano interface
class triggerB extends Chommand
{
    fun run()
    {
        b.broadcast();
    }
}

class stopPlay extends Chommand
{
    fun run()
    {
        spork ~stopPlay1();
    }
}

class stopPlayRec extends Chommand
{
    fun run()
    {
        spork ~stopPlay2();
    }
}

// The command for the "abandon" & "wrap" buttons
class triggerC extends Chommand
{
    int which; // change submit to 0 or 1?

    fun @construct(int which) {which => this.which;}

    fun void run()
    {
        which => submit;
        c.broadcast();
    }
}

// The command for the "discard" & "save" buttons
class triggerD extends Chommand
{
    int which; // change submit to 0 or 1?

    fun @construct(int which) {which => this.which;}

    fun void run()
    {
        which => submit;
        d.broadcast();
    }
}

//when a gift is selected...
class openGiftBox extends Chommand
{
    gift @ targetGift; // the selected gift

    fun @construct(gift target) { 
        target @=> targetGift;
    }

    fun run()
    {
        targetGift @=> curGift;
        
        if (targetGift.getStatus() == "Empty") // Then let user fill in gift
        {
            if (inProg == 0)
            {
                j.broadcast();
            }
        }

        else // Unwrap gift
        {
            e.broadcast();
        }
    }
}

// The command for the "discard" & "save" buttons
class triggerBack extends Chommand
{
    fun void run()
    {
        f.broadcast();
    }
}

// When the user opens the gift card
class openCard extends Chommand
{
    fun run()
    {
        g.broadcast();
    }
}

// The command for the "Leave an audiovisual gift" button
class openRecordGUI extends Chommand
{   
    fun void run()
    {
        h.broadcast();
    }
}

// When the user opens the gift audio
class openAudio extends Chommand
{
    fun run()
    {
        i.broadcast();
    }
}

// Scale an object (e.g. grow on hover and shrink on leave)
// Copy pasted from commands.ck in Chodash button example
class ScaleCommand extends Chommand 
{
    GGen @ target;
    float scale; 
    fun @construct(GGen target, float scale) { target @=> this.target; scale => this.scale; }
    fun void run() 
    { 
        target.sca(scale); // If target is selected, we don't mess with its size
    }
}

// Make an object disappear, with conditions
class recordGUIHover extends Chommand
{
    GCube @ target;
    int state;
    fun @construct(GCube target, int state) { target @=> this.target; state => this.state; }

    fun void run()
    {
        if (this.state == 1) {target.scaZ(0);}
        else if (this.state == -1) {target.scaZ(0.09);}
        10::ms => now;
    }
}

// Change a GText's color
class ColorCommand extends Chommand
{
    GText @ target;
    vec3 color;
    fun @construct(GText target, vec3 color) { target @=> this.target; color => this.color; }
    fun void run() 
    { 
        target.color(color);
    }
}

// Change a TextField's color
class ColorCommandTF extends Chommand
{
    TextField @ target;
    vec3 color;
    fun @construct(TextField target, vec3 color) { target @=> this.target; color => this.color; }
    fun void run() 
    { 
        target.color(color);
    }
}

// For the record button
class triggerRecord extends Chommand
{
    fun void run()
    {
        if (tempFull == 0) {spork ~triggerR();}
        else {spork ~playTemp();}
    }
}

// For the record button
class triggerStop extends Chommand
{
    fun void run()
    {
        spork ~triggerS();
    }
}

// The command for the piano button
class switchToPiano extends Chommand
{
    fun run()
    {
        if(yesPiano != 1) {spork ~memoToPiano();}
    }
}

// The command for the memo button
class switchToMemo extends Chommand
{
    fun run()
    {
        if(yesPiano == 1) {spork ~stopPlay2();}
    }
}

// The command when "exit room is clicked"
class exitRoom extends Chommand
{
    fun void run()
    {
        spork ~entrance();
    }
}

// The command when the user hovers onto the room name
class exitRoomMaybe extends Chommand
{
    fun void run()
    {
        spork ~erm();
    }
}

// The command when the user stops hovering on the room name
class stayRoom extends Chommand
{
    fun void run()
    {
        spork ~stayR();
    }
}

// Bind commands to buttons
// Stray kids
firstTF.onSubmit(new triggerA());
labubu.onClick(new stopPlay());
// Entrance interface
roomExit.onClick(new exitRoom());
roomExit.onHover(new exitRoomMaybe());
roomExit.onLeave(new stayRoom());
bench.onClick(new triggerB());
// Edit gift interface
abandon.onClick(new triggerC(0));
wrap.onClick(new triggerC(1));
ab.onClick(new openRecordGUI());
// Especially during hovering
abandon.onHover(new ColorCommand(canc, @(1,0.7,1)));
abandon.onLeave(new ColorCommand(canc, @(1,0.2,1)));
wrap.onHover(new ColorCommand(okay, @(0.7,0.6,0)));
wrap.onLeave(new ColorCommand(okay, @(0.2,0.5,0)));
ab.onHover(new ColorCommandTF(audioButton, @(1,1,0)));
ab.onLeave(new ColorCommandTF(audioButton, @(0,1,0)));
// Edit recording interface
discardButton.onClick(new triggerD(0));
saveButton.onClick(new triggerD(1));
recordButton.onClick(new triggerRecord());
stopButton.onClick(new triggerStop());
pianoButton.onClick(new switchToPiano());
memoButton.onClick(new switchToMemo());
// Especially during hovering
discardButton.onHover(new recordGUIHover(discardBoxIn, 1));
discardButton.onLeave(new recordGUIHover(discardBoxIn, -1));
saveButton.onHover(new recordGUIHover(saveBoxIn, 1));
saveButton.onLeave(new recordGUIHover(saveBoxIn, -1));
recordButton.onHover(new recordGUIHover(recordBoxIn, 1));
recordButton.onLeave(new recordGUIHover(recordBoxIn, -1));
stopButton.onHover(new recordGUIHover(stopBoxIn, 1));
stopButton.onLeave(new recordGUIHover(stopBoxIn, -1));
// Edit interface for opening gift
goBack.onClick(new triggerBack());
openGiftCard.onClick(new openCard());
openGiftAudio.onClick(new openAudio());
// Especially during hovering
goBack.onHover(new ColorCommandTF(back, @(1,1,0)));
goBack.onLeave(new ColorCommandTF(back, @(0,1,0)));
openGiftCard.onHover(new ColorCommandTF(openGC, @(1,1,0)));
openGiftCard.onLeave(new ColorCommandTF(openGC, @(0,1,0)));
openGiftAudio.onHover(new ColorCommandTF(openGA, @(1,1,0)));
openGiftAudio.onLeave(new ColorCommandTF(openGA, @(0,1,0)));

while(true)
{
    GG.nextFrame() => now;
    Button.update();
    Keyboard.update();
    Mouse.update();
    Text.update();
}
