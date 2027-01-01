# Design: More words, sooner

## Before

Simulated learners who forget (`test/learning/variety_sim.dart`), 30 sessions of 30 cards, two a day, eight runs each. The learner understands English. `variety_sim.dart` explains the columns.

```
script   learner   deck |words1    3    5   30|pool1    3    5   30|lett  share  gap  day  max stale    new  right| letters kept  words kept acq
latn-es  weak       295 |     9   16   20   75|  246  282  287  295|  29    82%   35  34%  2.6    14    0%(0)   77%|         6.1        49.2   33
latn-es  average    295 |    11   26   44  186|  253  293  295  295|  15    93%   55  14%  2.0     8    0%(0)   89%|         6.4       111.3   33
latn-es  strong     295 |    12   34   56  240|  260  295  295  295|  11    96%   56  13%  1.8     7    0%(0)   94%|         6.5       172.3   33
hebr     weak       355 |     0    3    8   53|    0   10   49  355|  41    50%   37  32%  1.9    20    0%(2)   66%|        35.0        36.6   41
hebr     average    355 |     1    9   16  108|    1   56  197  355|  41    73%   53  17%  1.6    11    0%(4)   81%|        37.7        78.3   41
hebr     strong     355 |     1   11   19  182|    2  145  328  355|  41    81%   52  16%  1.5    11    0%(3)   89%|        36.3       135.2   41
arab     weak       352 |     1    7   13   62|    1   23   48  352|  32    59%   36  34%  1.9    17    0%(0)   69%|        27.6        38.8   32
arab     average    352 |     1   11   17  172|    2   40  117  352|  32    79%   51  17%  1.8    12    0%(0)   84%|        29.7        99.4   32
arab     strong     352 |     2   13   21  220|    5   87  288  352|  32    86%   52  15%  1.6    11    0%(3)   90%|        30.3       154.7   32
cyrl     weak       263 |     0    3    7   68|    0   21   61  263|  33    61%   35  33%  1.7    19    0%(0)   70%|        28.3        40.9   33
cyrl     average    263 |     1    7   15  160|    1   42  139  263|  33    79%   54  15%  1.8    12    0%(0)   83%|        30.5        95.8   33
cyrl     strong     263 |     2   10   19  219|    3   89  210  263|  33    85%   54  14%  1.7    11    0%(0)   90%|        31.0       158.5   33
jpan     weak       409 |     0    3    9   37|    1   10   23  208|  71    24%   36  31%  1.6    22    0%(2)   58%|        45.6        18.9   61
jpan     average    409 |     1    8   14   72|    2   23   52  262| 116    25%   58  15%  1.5    16    0%(2)   63%|        86.4        39.1  108
jpan     strong     409 |     2   12   20   75|    3   32   69  286| 155    25%   60   8%  1.5    12    1%(3)   67%|       121.5        51.5  149
hans     weak        50 |     0    2    5   27|    0    4    6   47|  70    23%   37  33%  1.9    18    0%(0)   59%|        46.5        16.6   62
hans     average     50 |     0    5   10   50|    0    5   10   50|  88    39%   52  21%  1.8    14    0%(0)   72%|        74.5        43.7   88
hans     strong      50 |     1    7   13   50|    1    8   15   50|  88    51%   48  25%  1.6    19    0%(0)   80%|        74.3        46.0   88
hang     weak       295 |     0    0    2   42|    0    0    2  198|  75    24%   36  30%  1.5    27    0%(2)   59%|        50.3        21.5   66
hang     average    295 |     0    2    7   84|    0    2   10  295| 108    31%   57  15%  1.5    15    0%(2)   67%|        88.8        53.4  108
hang     strong     295 |     0    5   12   90|    0    6   21  295| 108    47%   57  12%  1.3    15    0%(2)   77%|        95.4        74.2  108
deva     weak       294 |     0    5   10   46|    1   21   42  287|  69    25%   47  23%  1.6    16    0%(0)   61%|        47.9        22.6   64
deva     average    294 |     2   10   16  102|    3   40   68  294|  69    53%   55  14%  1.5    12    0%(3)   73%|        59.6        70.6   69
deva     strong     294 |     2   10   16  150|    7   55   94  294|  69    66%   55  14%  1.5    13    0%(4)   82%|        60.8       114.7   69
```

What it says:

- **From the third session on the pool is not the problem, the choice is.** With Russian, 139 words could be written after session 5 and 15 had been asked. Words are a quarter of the cards while letters are left, the same three come back for every due letter, and a letter that is met is asked alone three to five times.
- **In sessions 1 and 2 the pool is the problem.** Two or three words at most can be written with the first letters; in Korean two after session 3.
- **Words were hardly ever learned.** A word needs two good recalls, and the count began again with every session, so after 30 sessions an average learner of Russian had 12 words that spaced repetition looked after.
- **Chinese has 50 words in all**, and an average learner has met every one after 30 sessions.

## Decisions

- **D1 A letter in a word.** When the planner picks a letter to be asked from memory that was met before (learning, or practice ahead of its date), it looks for a word of known letters that holds it and asks that instead: first words never asked, then those longest ago, never one of today. The word's answer is already counted for each of its letters (`_reviewLetters`). Missed letters, letters not met and look-alike pairs stay alone. Words are at most half of the cards while letters are left.
- **D2 Words in turn.** The word that reviews due letters was the one holding most of them, which is the same one tomorrow. Words of today count far less, and words not met yet more.
- **D3 A rest for the word written well today.** Its second recall counts tomorrow, when it also teaches more. For that, an adult's word keeps its count of recalls from one session to the next (`mastery.dart`); from then on spaced repetition decides when it is due. A word missed comes back after a few other cards, no longer as the next but one.
- **D4 One unknown letter, shown.** While fewer than a handful of new words can be written, a short word with exactly one letter not known yet, begun or among the next ones, is offered to copy. It changes nothing in what the app believes of that letter.
- **D5 A mixed order.** New words are sorted by length and by how well they are understood, which is the same order for everybody and every day. Each session now moves them by up to a letter or so.
- **D6 Scribbles words.** About a thousand words per Scribbles language stand there already, explained by the writers. Words whose meaning the packs already have are left out. They are read at run time from `assets/scribbles/<lang>.json`, so nothing is stored twice. For scripts other than Latin the sound is taken from the sentence's reading when both have the same number of words, and a word without a sound is left out. Arabic is not read at all: its readings carry the endings of the sentence, which the word alone does not have.
The meaning is cut to its first senses, 24 characters at most, and words of more than five kana are left out: on a phone both got too small to read.
- **D7 Korean blocks.** A syllable block is known when its letters are. Before, each block of a word had to be learned as an item of its own.
- **D8 Another example.** The example word on a letter's card follows the number of times the letter was met.
- **D9 A word two languages share.** A word written the same in another language of the learner (casa) rests there for the day as well, unless it is due.

## After

The same learners and seeds, with the words of the packs only. `known5`, `30`: letters known after 5 and 30 sessions; `wacq`: words learned, so that spaced repetition looks after them.

```
script   learner   deck |words1    3    5   30|pool1    3    5   30|lett  share  gap  day  max stale    new  right| letters kept  words kept known5  30  wacq
latn-es  weak       295 |     9   19   28  127|  246  278  290  295|  30    86%   60  19%  2.1     9    0%(0)   77%|         6.4        90.5    32   33   101
latn-es  average    295 |    14   34   53  230|  253  290  295  295|  15    94%   83   9%  1.6     7    0%(0)   88%|         6.6       175.4    33   33   183
latn-es  strong     295 |    14   38   66  295|  265  295  295  295|  10    96%   76   4%  1.4     5    0%(0)   94%|         6.5       239.1    33   33   288
hebr     weak       355 |     1   10   18  115|    0   10   52  355|  41    61%   55  21%  1.8    13    2%(1)   69%|        35.8        65.6    13   41    69
hebr     average    355 |     2   13   24  203|    1   41  229  355|  41    76%   85   9%  1.5     9    1%(1)   82%|        38.2       151.9    23   41   149
hebr     strong     355 |     4   17   31  284|    3  110  338  355|  41    83%   93   4%  1.2     9    1%(1)   89%|        37.8       229.3    32   41   237
arab     weak       352 |     1   12   22  140|    1   18   52  352|  32    70%   52  22%  1.8    12    1%(1)   71%|        29.9        75.0    15   32    73
arab     average    352 |     2   16   26  215|    4   41  127  352|  32    82%   89  10%  1.6     9    1%(1)   84%|        30.4       159.7    22   32   150
arab     strong     352 |     3   17   31  288|    4   74  265  352|  32    87%  104   4%  1.4     8    0%(1)   90%|        30.7       235.3    29   32   243
cyrl     weak       263 |     2   10   17  110|    0   16   64  263|  33    69%   56  20%  1.9    12    1%(1)   70%|        30.5        74.6    15   33    81
cyrl     average    263 |     2   14   23  205|    1   47  138  263|  33    82%   80   8%  1.4     9    1%(1)   84%|        31.2       159.4    23   33   168
cyrl     strong     263 |     4   17   31  263|    4   97  219  263|  33    87%   76   5%  1.4     8    1%(1)   90%|        31.6       214.7    30   33   258
jpan     weak       409 |     1   11   19  101|    0    8   24  229|  78    34%   39  25%  1.9    13    4%(1)   58%|        53.1        27.7    13   73    18
jpan     average    409 |     3   13   22  130|    2   20   47  261| 118    31%   66  12%  1.6    12    3%(1)   62%|        88.4        60.4    21  113    30
jpan     strong     409 |     4   15   25  139|    3   30   63  284| 154    29%   97   6%  1.3    13    2%(1)   67%|       124.4        91.6    26  151    39
hans     weak        50 |     1    6    8   47|    0    3    5   48|  73    31%   39  31%  2.1    17    8%(1)   60%|        50.2        24.3    13   67    20
hans     average     50 |     2    7   12   50|    0    5   10   50|  88    36%   62  20%  1.6    15    4%(1)   72%|        75.6        43.9    21   88    50
hans     strong      50 |     2    9   15   50|    1    8   13   50|  88    39%   60  18%  1.5    13    4%(1)   82%|        77.3        46.4    27   88    50
hang     weak       295 |     0    6   12  108|    0    4   15  290| 101    35%   43  24%  1.8    14    3%(1)   64%|        75.0        33.3    19   98    21
hang     average    295 |     0   11   20  170|    1   16   50  295| 103    57%   95   9%  1.4    11    1%(1)   75%|        98.3       118.0    36  108   101
hang     strong     295 |     0   13   25  232|    1   26  107  295| 103    67%  107   4%  1.2     8    0%(1)   85%|       100.4       189.2    46  108   177
deva     weak       294 |     1   11   17  108|    1   15   44  291|  69    41%   44  24%  1.9    12    2%(1)   62%|        52.0        40.3    15   68    36
deva     average    294 |     2   16   25  195|    3   40   74  294|  69    62%   97   8%  1.4    10    1%(1)   77%|        62.5       134.2    23   69   115
deva     strong     294 |     4   17   31  244|    6   48  100  294|  69    72%  108   5%  1.1     9    0%(1)   84%|        63.8       200.7    29   69   195
```

With the words of the Scribbles, where they are used:

```
script   learner   deck |words1    3    5   30|pool1    3    5   30|lett  share  gap  day  max stale    new  right| letters kept  words kept known5  30  wacq
latn-es  weak       713 |     9   20   31  131|  559  679  707  713|  30    86%   59  19%  2.0     9    0%(0)   78%|         6.2        92.3    33   33   100
latn-es  average    713 |    11   29   49  238|  613  707  713  713|  17    93%   85   9%  1.7     7    0%(0)   88%|         6.3       178.1    33   33   177
latn-es  strong     713 |    13   35   65  334|  629  713  713  713|  13    96%   84   4%  1.4     5    0%(0)   94%|         6.4       265.5    33   33   265
hebr     weak       929 |     1    9   16  104|    0   16   87  929|  41    58%   54  22%  1.7    12    1%(1)   67%|        35.5        63.9    13   41    66
hebr     average    929 |     2   14   26  222|    1   71  483  929|  41    76%   83   9%  1.5    11    1%(1)   81%|        37.6       155.4    21   41   137
hebr     strong     929 |     5   17   32  296|    6  306  901  929|  41    83%  104   4%  1.3     7    0%(1)   90%|        38.1       238.1    31   41   229
jpan     weak       714 |     1   12   19  106|    0   14   39  479|  75    35%   31  28%  2.0    13    3%(1)   57%|        49.3        24.9    14   68    15
jpan     average    714 |     3   15   24  143|    3   31   79  539| 121    29%   72  10%  1.5    13    2%(1)   62%|        90.5        61.7    21  115    24
jpan     strong     714 |     5   19   32  154|    5   55  123  590| 163    27%  106   4%  1.2    14    2%(1)   68%|       129.7        96.7    28  157    33
hang     weak       459 |     0    7   14  112|    0    7   20  438|  98    37%   41  24%  1.8    12    2%(1)   63%|        70.5        32.6    18   92    22
hang     average    459 |     0   13   23  188|    1   21   77  459| 105    57%  114   8%  1.4    12    1%(1)   77%|        97.9       126.9    36  108   109
hang     strong     459 |     0   14   30  250|    1   40  191  459| 102    69%  132   4%  1.1     9    0%(1)   85%|       101.0       204.1    47  108   182
```

- Nobody keeps fewer words a week later than before, nor fewer letters, but for 0.1 letter in Spanish with the words of the Scribbles (6.4 to 6.3). Letters known after five sessions are the same to within two, and more in Korean.
- The cost: 1 to 4% of the word cards hold one letter not known yet (8% for the weak learner of Chinese), and never two.
- The words of the Scribbles widen what can be written far more than what is met in 30 sessions: the number of cards is then the limit.

What this cannot show: whether it is less boring; real times; real forgetting. The memory of the learners is our own model. It assumes that a Korean block is nearly known with its letters, and that a letter copied inside a word teaches half of what it teaches alone. Compare the rows, do not read them as people.

## Two languages

`varietyPairs` in `variety_sim.dart`, words of the packs; who learns French with Italian reads English, Spanish with English reads French. The columns are explained at `pairHeader`. Before (5286bc8):

```
pair               learner  |  share  least |   words  lett kept word kept |  both   day  soon
latn-fr+latn-it    weak    |  52/48    35% |   34/47      13/5     21/28 | 135.8  25.4  24.9
latn-fr+latn-it    average |  51/49    38% |  77/104      13/5     49/59 | 173.8  53.0  52.4
latn-fr+latn-it    strong  |  50/50    38% |  98/132      12/5     72/94 | 183.0  57.9  59.0
latn-es+latn-en    weak    |  52/48    28% |   36/34       4/0     23/24 | 107.8  39.3  41.1
latn-es+latn-en    average |  53/47    38% |  118/73       5/0     66/47 | 206.4  67.8  70.4
latn-es+latn-en    strong  |  55/46    35% |  159/89       5/0    111/64 | 193.8  48.8  51.0
cyrl+hebr          weak    |  51/49    42% |   39/24     25/25     18/10 |   0.0   0.0   0.0
cyrl+hebr          average |  52/48    38% |   90/40     30/37     54/29 |   0.0   0.0   0.0
cyrl+hebr          strong  |  53/47    33% |  111/50     31/37     82/40 |   0.0   0.0   0.0
```

After:

```
pair               learner  |  share  least |   words  lett kept word kept |  both   day  soon
latn-fr+latn-it    weak    |  52/48    37% |   62/70      13/5     36/46 |  99.5   4.6   4.8
latn-fr+latn-it    average |  51/49    40% | 106/124      14/6     80/92 | 100.4   4.4   6.3
latn-fr+latn-it    strong  |  49/51    38% | 148/172      14/6   117/137 |  76.1   2.1   3.6
latn-es+latn-en    weak    |  52/48    33% |   70/76       4/0     46/48 | 103.3  10.4  12.1
latn-es+latn-en    average |  53/47    38% | 133/115       5/0     95/89 | 132.9   7.9   9.6
latn-es+latn-en    strong  |  55/45    35% | 185/159       5/0   146/125 | 102.0   2.9   4.3
cyrl+hebr          weak    |  52/48    40% |   67/52     26/26     23/15 |   0.0   0.0   0.0
cyrl+hebr          average |  52/48    35% |  118/80     31/37     77/54 |   0.0   0.0   0.0
cyrl+hebr          strong  |  53/47    37% | 155/108     31/38    122/87 |   0.0   0.0   0.0

```

- Each language has about half of the cards, and on no day less than a third.
- A word both languages share came often before: with the average learner of French and Italian 53 times on a day the other language had asked for it. Now 4 times; three in four of what is left are words that are due, the others reviews ahead of their date.

## Progress from 1.2.1

`test/app/stored_words_test.dart` opens a store written by 1.2.1 (4005056, twelve days of two simulated learners). There 114 of 144 Russian words, and 170 of 212 Spanish ones, are one good recall away from learned. Nothing is recalculated when the store is opened: on the first day exactly as much is due as 1.2.1 would have asked. Each half learned word is learned when it is next written, a few a day, and only then gets a date. In the two weeks after, the fullest round of eight runs starts with 24 to 30 items due for Russian and 15 to 24 for Spanish, of 60 cards a day: reviews do grow, as words are now reviewed at all. After two months away, 37 (Russian) and 58 (Spanish) are due on the first day; they were due in 1.2.1 as well, and are worked off in two days.

## Words for a beginner

Words of two to seven letters, with those of the Scribbles where they are used, and how many can be written with the first 5 to 30 letters taught (`test/learning/word_counts_test.dart`).

```
track     letters  words | with the first 5   10   15   20   30 letters 
latn-en       26    702 |               4   34   98  440  702         
latn-es       33    713 |               2   25   67  434  678         
latn-fr       42    781 |               2   11   63  461  673         
jpan         262    714 |               6   16   40   78  120         
arab          32    352 |               4   21   49   99  254         
hans          88     50 |               2    4    9   10   14         
hant          88     50 |               2    4    9   10   14         
cyrl          33    263 |               5   28   54  113  206         
hebr          41    929 |               5   19  126  465  919         
deva          69    294 |               7   22   47   66  109         
hang         108    459 |               0   15   33   33   33         
grek          32    203 |               1    2   38   74  196         
latn-hr       27    226 |               0   18   83  159  226         
latn-it       28    209 |               1   46  136  197  209         
cyrl-mk       31    222 |               4   28   69  146  219         
latn-nah      26    138 |               1    5   35   55  138         
latn-pt       38    220 |               1   28   94  145  209         
latn-ro       31    223 |               2   17   95  161  222         
telu          66    184 |               2    2   24   54   93         
```

For the content writers, most needed first:

1. **Chinese, both scripts**: 50 words, 14 of them with the first 30 items. 72 of the 88 items stand in fewer than three words. Needed: words made only of characters that are taught.
2. **Korean**: none with the first 5 letters, 33 with the first 30. Needed: words of open syllables from the first letters.
3. **Japanese**: 140 of 262 items stand in fewer than three short words, most of them katakana, joined sounds and kanji.
4. **Nahuatl, Telugu, Greek**: 138, 184 and 203 words; one or two can be written with the first 5 letters, and 5, 2 and 2 with the first 10.
5. **Russian, Hindi** and the other languages without Scribbles: 200 to 300 words.
6. **Arabic**: the sound of each word alone for the words of the Scribbles; then they can be used here.
