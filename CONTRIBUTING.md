# Contributing

Pull requests are welcome: a new skin or a corrected credit.

## Add a skin

1. **Ask the author.** Only add an avatar if its author allows sharing it in this form. Say in the pull request where that is written.
2. **Build and pack it** with the [porting toolkit](https://git.gtahub.st/werry/skin-swapper). `scripts/package-skin.sh <pack folder>` makes a
   zip that is checked for missing files and personal paths.
3. **Upload the zip** to a file host such as workupload. No zips, meshes or textures in this repository.
4. **Add a row** to the [list in the README](README.md#skins), in alphabetical order:

   ```markdown
   | My Skin | Who made the avatar | Original character | `my_skin` | [Download](https://workupload.com/file/...). Texture edit by ... |
   ```

   The name is the one in `avatar.ini`, the folder is the skin's `slug`.

One skin per pull request, please. In the description, say who made what, and that you tried it in the game with both Jason and Lucia.

## Fix a credit

Change the row in the README and add a link that shows the right author. If you are the author, saying so is enough.

## What does not go in

- Avatars whose author forbids sharing or edits, or that were taken from someone's paid or private work.
- Sexually explicit content.
- Real names, e-mail addresses or folder paths of your computer, also inside the zip.
