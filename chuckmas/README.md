![alt text](assets/screenshot1.png)

## Merry Chuckmas: a ChucK Game for Sharing Love

Requirements: Install ChucK 1.5.5 or later, and then install Chodash. Follow instructions from the following links: https://chuck.stanford.edu/release/ and https://ccrma.stanford.edu/~brendan/chodash/ .

*Dec. 7 update: chuckmas+.ck adds a piano interface to the platform. You can record piano, or practice it if you can find how to open it in the entrance scene!*

To run the game, download chuckmas+.ck, the entire assets/ folder, and the rooms/ folder into a parent directory. In the rooms/ folder, create a new folder and name it anything of your preference (e.g.: sunflower). Then inside the "sunflower" folder you just created, create 5 empty folders, named "0", "1", "2", "3", & "4", respectively.

From the parent directory, run 

```
chuck chuckmas+.ck
```

You will be prompted to enter a room name; enter the name of the folder you just named ("sunflower"); the folder that contains subfolders 0-4.

![alt text](assets/entrance.png)

From there, explore the game, and wrap gifts for your people. Once a gift is wrapped, it is stored in your device; you are safe to terminate chuckmas+.ck without losing the gift you just wrapped, as next time you run chuckmas+.ck and enter the same room, the gift will be there waiting for you and your friend!

There is a piano in the scene, and you may play it by clicking on the bench in the main scene, or in the recording interface if you show the piano instead of the visualizer. You can also record playing the piano in the game as part of your audio message that is wrapped into the gift.

Exit a room and enter another room by clicking the room name at the top of the main scene.

To change the background music, replace assets/bgm.wav with a .wav file of your preference, and also rename it bgm.wav and place it in the assets/ directory. Or you can name the .wav file something else and change the path for background music in the chuckmas+.ck script (Line 38).

To edit the formatting of the gift letter or the gift title, go to functions giftMessage() and giftTitle() in chuckmas.ck (Lines 989-1007).

See [demo video](https://www.youtube.com/watch?v=xCO2YhsnwcQ)
