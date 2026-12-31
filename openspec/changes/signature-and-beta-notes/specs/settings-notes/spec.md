# Spec Delta: Settings notes

## Purpose

Tells the learner on the Settings page what has been checked and what has not, and who made the notebook.

## ADDED Requirements

### Requirement: What is beta
The Settings page SHALL say that letter shapes come from published open fonts, name the languages the author reads natively, and name every other language as beta because no native reader has checked it. It SHALL say that stroke orders are not checked by a teacher and what the red "beta" beside a demo means.

#### Scenario: A language is added
- **WHEN** a language is added to the language table and is not one the author reads natively
- **THEN** the Settings page names it as beta

### Requirement: Signature
Above the credits the Settings page SHALL show "Made with love" and "by Tlatoāni" on two lines in a calligraphic hand, and below them a small link "tlatoani.net". The link SHALL open https://tlatoani.net in a new tab. The signature SHALL draw no frames while the page is idle.

#### Scenario: The link
- **WHEN** the learner taps tlatoani.net
- **THEN** the site opens in a new tab and Escriba stays open

### Requirement: Version
The version and build date SHALL be written once, small and in pencil, under the link of the signature, and nowhere else on the screen.

#### Scenario: Any other page
- **WHEN** a released build shows a page other than Settings
- **THEN** no version is drawn over the desk or the notebook
