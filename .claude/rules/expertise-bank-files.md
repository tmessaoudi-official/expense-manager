---
paths:
  - "packages/engines/lib/src/imports/**"
  - "app/lib/imports/**"
  - "**/test/**/eng_015*"
  - "app/test/imports/**"
---

# Expertise: files that banks give (CSV, Excel)

Sources opened 2026-12-26 unless a rule says [Unverified]. No real export was seen yet: the headers known to the code
come from memory of common French exports. [Unverified until one is in `samples/`]

## How an expert thinks here
- The person who does this for a living loads statements for an accountant. They fear the file that loads without a word
  and is wrong, far more than the one that is refused.
- A wrong month and a thousandfold amount both look right. What the file does not settle is asked.
- Each row is in the answer: read, or listed with its number. The count of both is the count of the file.
- A file is hostile until read: it can lie about its size, its name, and where its parts are.

## Rules
1. CSV has no standard, only a description. A field that holds a line end, a quote or the delimiter is quoted, and a
   quote inside is doubled. [Source: https://www.rfc-editor.org/rfc/rfc4180.txt, section 2]
2. Banks break it. A quote that nothing closes is a character: a reader that waits for the closing one loses the rows
   behind it. `csv` 8.1.0 waits. [Source: its `csv_decoder.dart`, read 2026-12-26]
3. Bytes 80 to 9F are the difference between Windows-1252 and Latin 1: the euro sign and the curly quotes.
   [Source: https://encoding.spec.whatwg.org/index-windows-1252.txt, compared with the table in the code]
4. Excel keeps 15 significant digits, so a stored amount can carry noise. [Source: https://learn.microsoft.com/en-us/
   office/troubleshoot/excel/floating-point-arithmetic-inaccurate-result]
5. Excel takes 1900 for a leap year, so its days before 1 March 1900 are one off. [Source: https://learn.microsoft.com/
   en-us/office/troubleshoot/excel/wrongly-assumes-1900-is-leap-year]
6. The same day is 46093 in the system of 1900 and 44631 in the one of 1904. [Source: the two files LibreOffice wrote,
   `app/test/fixtures/statement_1900.xlsx` and `statement_1904.xlsx`]
7. In `.xlsx` a date is a number with a format that shows a day or a year. The formats 14 to 17 and 22 are dates without
   a code in the file. [Source: https://learn.microsoft.com/en-us/dotnet/api/
   documentformat.openxml.spreadsheet.numberingformat for the codes]
8. An `.xlsx` behind a password is written like the old `.xls`. [Unverified: from memory]
9. In a zip each part has a sum, and its name has none. A part that is named and missing is damage.
   [Source: run here: every byte of a file changed three ways, 20,000 files, no amount changed]

## Classic failures
- 03/04 read as 4 March because the first rows fitted. 14,500 dinars read as 14 500.
- A debit column with a minus in it, turned round a second time.
- The date of value taken for the date of the operation.
- An empty line skipped without counting it: the line number shown to the user is then wrong.
- A test file made by the author of the reader: it shares its errors.

## What counts as evidence
- A file written by another program, and the rows a person reads in it.
- The number of lines read and refused, equal to the lines of the file.
- A changed byte, a cut file, a file that lies about its size: refused, or read the same.

## Review lens
1. Which row of the file is in neither list?
2. What did the reader decide that the file does not say? Was it asked?
3. What does a file do that is cut, damaged, huge, or something else under this name?
4. Is there a real export of the user's bank to try? Try it in `samples/`, and commit nothing of it.
