# CalcQuiz

A lightweight Windows desktop calculator with a built-in quiz and scoring module, written in AutoIt3 as a single script.

CalcQuiz combines two tools in one window: an everyday calculator that evaluates complete mathematical expressions (including trigonometric, logarithmic and power functions), and a self-testing quiz that generates questions automatically, checks the user's answers and produces a scored report at the end.

- Version: 1.0.0
- Interface language: Traditional Chinese (all user-visible text; this document refers to the labels by their English meaning)
- Distribution: one `.au3` source file, no installer, no external dependencies, no registry writes
- License: MIT

---

## 1. Project Name

CalcQuiz (calculator + quiz).

The name is used for the window title, the repository and the executable. The installed window title is `CalcQuiz 1.0.0` followed by a separator and the Chinese subtitle "Calculator and Quiz".

---

## 2. Introduction

CalcQuiz is a small, self-contained desktop program for Windows. It is intended for users who want a calculator that evaluates a whole expression at once, and who also want a quick way to practise mental arithmetic and basic function evaluation. The quiz generates its questions with the same evaluation engine that the calculator uses, so a question and its official answer can never disagree.

The program is written in AutoIt3 and consists of a single script that creates one resizable window with two pages: **Calculator** and **Quiz**. There is no background service, no database and no configuration file; everything lives in memory while the window is open.

---

## 3. Main Features

| Area | Capability |
| --- | --- |
| Calculator | Free-form expression input, live preview, exact evaluation on `=` |
| Function calculation | Trigonometric, inverse trigonometric, root, absolute value, natural and common logarithm, exponential, power, factorial, constants |
| Quiz and scoring | Automatic question generation, answer checking with tolerance, per-question feedback, final report with score and grade |
| Interface | Two pages in one window, resizable layout, colour-coded keys, large result area, status bar |
| Input methods | On-screen keypad, physical keyboard, or a mixture of both |
| Error handling | Division by zero, malformed expressions, unbalanced parentheses and out-of-domain arguments are reported without discarding the typed expression |

---

## 4. Calculator Features

### 4.1 Expression input

- The expression is displayed on a read-only input line. Characters are appended by pressing the on-screen keys or by typing on the physical keyboard.
- The line shows the expression exactly as the user builds it, using the typographic symbols for multiplication, division and minus; these are converted internally to the operators the parser expects.
- The clear key empties the whole expression, the backspace key removes the last character, and the sign key toggles the sign of the number currently being entered.
- The constant keys insert pi and Euler's number.

### 4.2 Evaluation

- The equals key evaluates the expression and writes the result into the large result area.
- Precedence follows standard mathematics: parentheses, then factorial and percent, then power (right associative), then unary sign, then multiplication and division, then addition and subtraction.
- The percent sign is context sensitive in the usual calculator way: `100 + 50%` adds fifty percent of the preceding term and yields `150`, while a bare `50%` yields `0.5`.
- Results are rounded to a fixed number of significant digits and trailing zeros are removed, so integers are displayed as integers (`24`, not `24.000000`).
- The status bar confirms every successful evaluation.

### 4.3 Error reporting

When an expression cannot be evaluated, the result area shows a short message in red, the status bar repeats it, and the expression is kept so the user can correct it. The reported conditions are:

- **Division by zero** - the expression divides by zero.
- **Syntax error** - the expression is incomplete or contains an unexpected token, for example `5+`.
- **Unbalanced parentheses** - opening and closing parentheses do not pair up.
- **Factorial out of range** - the factorial argument is negative or too large.
- **Argument out of domain** - for example the square root of a negative number, the logarithm of zero, or an inverse sine argument outside the interval from minus one to one.

All of these messages are displayed in Traditional Chinese on screen.

---

## 5. Function Calculation

The function row above the keypad provides the following operations. Each button inserts the function name followed by an opening parenthesis, so arguments are always written explicitly.

| Button | Meaning | Example |
| --- | --- | --- |
| `sin` `cos` `tan` | Trigonometric functions, evaluated in degrees or radians according to the current angle mode | `sin(30)` = `0.5` in degree mode |
| `asin` `acos` `atan` | Inverse trigonometric functions, returning degrees or radians according to the angle mode | `asin(0.5)` = `30` in degree mode |
| angle-mode key | Toggles between degrees and radians; the button label always states the mode that is currently active | `sin(30)` = `0.5` in degrees, `-0.988` in radians |
| square root | Square root, also accepted as a prefix over a number | `sqrt(49)` = `7` |
| `abs` | Absolute value | `abs(-7)` = `7` |
| `ln` | Natural logarithm, base e | `ln(e)` = `1` |
| `log` | Common logarithm, base 10 | `log(100)` = `2` |
| `exp` | Exponential function, e raised to the argument | `exp(1)` = `2.718281828` |
| `^` | Power, right associative | `2^8` = `256`, `2^3^2` = `512` |
| `!` | Factorial, applied to the preceding value | `5!` = `120` |

Function names are matched case-insensitively, so `sin(30)` and `SIN(30)` behave identically. Nested calls such as `sin(cos(0)+1)` or `log(sqrt(100))` are supported.

---

## 6. Quiz and Scoring Module

### 6.1 Starting a quiz

- The number of questions is chosen from a drop-down list: **5**, **10** or **20**; the default is 10.
- The start button generates the first question and moves the focus into the answer box. While a quiz is running the same button is relabelled as a restart button, so a new round can begin at any time.
- The progress indicator in the upper right corner of the page shows the current question number and the total during the quiz, and the number of correct answers once the quiz has finished.

### 6.2 Question types

Roughly seven out of ten questions are pure arithmetic and the rest are function questions:

- Addition or subtraction of two two-digit numbers.
- Exact division, generated so that the dividend is an exact multiple of the divisor.
- Mixed multiplication with addition or subtraction.
- Parenthesised expressions such as `(6 + 2) * 4`.
- Trigonometric values at common angles, shown with an explicit degree sign, for example `sin(30)` degrees, `cos(60)` degrees, `tan(45)` degrees.
- Square roots, logarithms, factorials and powers, for example `sqrt(49)`, `log(100)`, `5!`, `2^8`.

The official answer of every question is computed by the program's own parser rather than stored in a table, so the question text and the answer can never drift apart. Function questions are always generated and evaluated in degree mode, and the degree sign is printed on screen to remove any ambiguity.

### 6.3 Answering

- The answer box accepts either a plain number (`32`) or a whole expression (`(6+2)*4`), which is evaluated with the same engine.
- `Enter` or the submit button records the answer; the focus then returns to the answer box for the next question.
- Numeric comparison uses a relative tolerance of `1E-6`, so small floating-point differences such as `0.5` versus `0.4999999999` are accepted.
- After each submission a single feedback line reports whether the answer was correct and, if not, what the correct answer was. The question counter advances immediately.
- An empty answer is rejected with a prompt and does not consume a question.

### 6.4 Final report

When the last question has been answered, the read-only report area shows the number of questions, the number answered correctly and incorrectly, the accuracy, the score and the grade, followed by a question-by-question comparison. The layout is:

```
Quiz result
------------------------------
Questions: 10   Correct: 9   Wrong: 1
Accuracy: 90%   Score: 90   Grade: excellent

Per-question review:
 1. 12 + 30   your answer: 42   correct
 2. 8 * 7     your answer: 54   wrong   correct answer: 56
 ...
```

The report itself is rendered in Traditional Chinese; the block above is an English translation of the same layout.

- The **score** is the percentage of correct answers, rounded to the nearest integer.
- The **grade** is one of four levels: excellent from 90, good from 75, pass from 60, and needs improvement below 60.

---

## 7. Runtime Environment

- Operating system: Windows 7 or later, 32-bit or 64-bit. The program has been exercised on Windows 10 and Windows 11.
- Runtime: nothing beyond the Windows GUI libraries. The script runs directly under the AutoIt3 interpreter, or compiles into a standalone `.exe` that needs no AutoIt installation.
- Display: the window opens at 760 by 620 pixels and can be enlarged. It cannot be shrunk below its designed minimum size.
- Fonts: Microsoft JhengHei UI for interface text and Consolas for the result area. Both ship with Windows; if one is missing, Windows substitutes an equivalent face.
- Storage: the program writes no files and no registry entries. Closing the window discards the current expression and the quiz results.

---

## 8. AutoIt3 Development Environment

- AutoIt3 version used: **3.3.18.0**.
- Required components: the interpreter, the syntax checker and the compiler shipped with the standard installer.
- Include files: only standard library headers (`GUIConstantsEx.au3`, `WindowsConstants.au3`, `Misc.au3`, `StringConstants.au3`). No third-party user-defined function library is required.
- Recommended editor: SciTE4AutoIt3, bundled with the installer, which provides syntax highlighting and a compile command.
- Syntax check:

```
Au3Check.exe -w 4 CalcQuiz.au3
```

The current source reports **0 errors, 0 warnings**.

---

## 9. How to Compile to EXE

Compile with the AutoIt compiler, either from the SciTE **Tools - Compile** menu or from the command line:

```
Aut2Exe.exe /in CalcQuiz.au3 /out CalcQuiz.exe /icon app.ico /compression 4
```

Notes:

- `/icon` is optional. The repository ships no icon file, so either omit the switch or supply your own `.ico`.
- `/compression` accepts 0 to 4; higher values produce a smaller executable at a slightly slower start-up.
- `/x86` or `/x64` forces a target architecture. The default build runs on both.
- The compiled executable is standalone and does not require AutoIt3 on the target machine.
- Compiling is optional: running the script with the interpreter is enough for day-to-day use.

---

## 10. How to Use

### 10.1 Calculator page

1. Start the program. The calculator page is shown first.
2. Click the keypad or type on the keyboard to build an expression, for example `12+3*4`.
3. The result area previews the value while the expression is being typed.
4. Press the equals key or `Enter` to commit the evaluation; the result stays visible and the status bar confirms the outcome.
5. Use the clear key to start over, the backspace key to delete one character, and the angle-mode key to choose degrees or radians before entering a trigonometric function.

Keys recognised on the physical keyboard: the digits `0` to `9` on the main row, the digits `0` to `9` on the numeric keypad, `+`, `-`, `*`, `/`, `.`, `Enter` for equals, `Backspace` to delete the last character and `Esc` to clear the whole expression. Parentheses, the power sign, the percent sign and the factorial sign are entered with the on-screen keys.

### 10.2 Quiz page

1. Click the quiz tab in the upper right corner.
2. Choose the number of questions, then press the start button.
3. Type the answer and press `Enter`, or click the submit button.
4. Read the feedback line; the next question appears immediately.
5. After the last question the report appears with the score, the grade and the question-by-question comparison.
6. Press the restart button to begin another round.

### 10.3 Switching pages

The two tabs in the header switch between the calculator and the quiz without closing either of them. The calculator keeps its expression and the quiz keeps its progress while the other page is in front.

---

## 11. File Structure

```
CalcQuiz/                 repository root
|-- CalcQuiz.au3          the complete program, single file, UTF-8 with BOM, CRLF
|-- README.md             this document, English, UTF-8 without BOM
|-- LICENSE               MIT licence text, plain ASCII
|-- 使用說明.txt            operation guide in Traditional Chinese, UTF-8 with BOM
`-- 測試案例.txt            acceptance test checklist in Traditional Chinese, UTF-8 with BOM
```

File names in the tree are given exactly as they appear on disk.

The development plan for this project is kept outside the repository, in the `AppData` folder of the parent directory, together with any runtime resources the program may later need. The repository root holds only source code and open-source documents.

### 11.1 Internal code layout

The single script is organised in the following order, which keeps future changes local:

| Section | Main functions | Responsibility |
| --- | --- | --- |
| Entry point | top of file | options, UI creation, message loop |
| UI construction | `_CreateUI`, `_ApplyStyle`, `_StyleBtn`, `_Layout` | controls, colours, fonts, pixel placement, resize handling |
| Window handling | `_WM_GETMINMAXINFO`, `_ShowPage`, `_FocusWindow` | minimum size, page switching, focus discipline |
| Event loop | `_MainLoop`, `_PollKeys`, `_HandleKey`, `_HandleToken` | button dispatch and physical keyboard polling |
| Expression handling | `_RefreshExpr`, `_LivePreview`, `_DoEquals`, `_ToggleSign`, `_SetResult`, `_SetStatus` | input line, preview, commit, sign toggle, feedback |
| Parser | `_Calc`, `_NormalizeExpr`, `_PExpr`, `_PTerm`, `_PUnary`, `_PPower`, `_PPostfix`, `_PPrimary`, `_PName`, `_PApply`, `_Factorial` | tokenising and recursive-descent evaluation |
| Quiz | `_QuizStart`, `_GenQuestion`, `_ShowQuestion`, `_QuizSubmit`, `_QuizFinish` | question generation, checking, scoring, report |
| Helpers | `_MaxNum`, `_BGR`, `_FmtNum` | numeric and colour utilities |

---

## 12. License

This project is released under the MIT License. The full text is in the `LICENSE` file:

```
MIT License

Copyright (c) 2026 <AUTHOR NAME>

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

The copyright holder placeholder is to be replaced with the actual author name or GitHub account before publication.

---

## 13. Planned Extensions

Deliberately left out of version 1.0.0, and listed here so they are not mistaken for missing features:

- Multi-language interface switching between Traditional Chinese and English.
- Persistent storage of quiz history.
- Unit conversion and number-base conversion.
- Graphical plotting.

Contributions that keep the single-file, dependency-free character of the program are welcome.