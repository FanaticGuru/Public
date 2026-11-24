# Snipper Extensions

These scripts add actions to Snipper's context menu. Select extensions by editing the `#Include` lines in the [extension loader](../Snipper%20-%20Load%20-%20Extensions.ahk); paths are relative to this folder.

- [Acrobat](Snipper%20-%20Extension%20-%20Acrobat.ahk) creates or saves a PDF using Adobe Acrobat.
- [Word](Snipper%20-%20Extension%20-%20Word.ahk) inserts a snip into Microsoft Word or saves it as a PDF.
- [Outlook](Snipper%20-%20Extension%20-%20Outlook.ahk) saves a snip and attaches it to an email.
- [OCR](Snipper%20-%20Extension%20-%20OCR.ahk) copies recognized text to the clipboard using Windows OCR. It is not included by default; add `#Include Snipper - Extension - OCR.ahk` to the loader to enable it.

Acrobat, Word, and Outlook actions require their respective desktop applications. Windows OCR may require a supported language pack.

The OCR extension incorporates [Descolada's OCR library](https://github.com/Descolada/OCR), based on work by malcev. Its [MIT copyright and license](OCR-LICENSE) are included here.
