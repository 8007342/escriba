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
- **Chinese has 50 words in all**, and an average learner has met every one after 30 sessions.

## Decisions

- **D1 A letter in a word.** When the planner picks a letter to be asked from memory that was met before (learning, or practice ahead of its date), it looks for a word of known letters that holds it and asks that instead: first words never asked, then those longest ago, never one of today. The word's answer is already counted for each of its letters (`_reviewLetters`). Missed letters, letters not met and look-alike pairs stay alone. Words are at most half of the cards while letters are left.
- **D2 Words in turn.** The word that reviews due letters was the one holding most of them, which is the same one tomorrow. Words of today count far less, and words not met yet more.
- **D3 A rest for the word written well today.** Its second recall counts tomorrow, when it also teaches more.
- **D4 One unknown letter, shown.** While fewer than a handful of new words can be written, a short word with exactly one letter not known yet, begun or among the next ones, is offered to copy. It changes nothing in what the app believes of that letter.
- **D5 A mixed order.** New words are sorted by length and by how well they are understood, which is the same order for everybody and every day. Each session now moves them by up to a letter or so.
- **D6 Scribbles words.** About a thousand words per Scribbles language stand there already, explained by the writers. They are read at run time from `assets/scribbles/<lang>.json`, so nothing is stored twice. For scripts other than Latin the sound is taken from the sentence's reading when both have the same number of words, and a word without a sound is left out.
