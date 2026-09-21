---
name: emojify
description: Emojify a Text :D
---

# Emojify a given text 

When called with some text in `` you should parse the text inside the backticks and replace each character with :alphabet-<character>: and ouput the final text in the clipboard

# RULES

1. Supported symbols are !?#@ and this is the mapping:
! - alphabet-exc
? - alphabet-ques
# - alphabet-pound
@ - alphabet-at

2. Only english letters are allowed
3. For unrecognized character - omit it 
4. Preserve white spaces
5. If ran with --2 you should suffcix every character with 2, i.e. :alphabet-<character>2:
6. If ran with --r you should randomize every character based on probability. Probability is 0.5, i.e. if generateRandomNumber() < 0.5 then :alhpabet-<character> else :alphabet-<character>2:
7. If ran with --s you should make sequence, i.e. one withou suffix, one with suffix 2, one without suffix,... etc


## Example Usage

```
/emojify `Monka` -> :alphabet-m::alphabet-o::alphabet-n::alphabet-k::alphabet-a:
/emojify --2 `Monka` -> :alphabet-m2::alphabet-o2::alphabet-n2::alphabet-k2::alphabet-a2:
/emojify --r `Monka` -> same as above just apply the random function
/emojify --s `Monka` -> :alphabet-m::alphabet-o2::alphabet-n::alphabet-k2:alphabet-a:
```

Output:
```
Successfuly copied to clipboard!
```

## Implementation

Always use the following Python script piped to `pbcopy`. Replace `TEXT` with the parsed input and `MODE` with the flag.

```bash
python3 -c "
import random

text = 'TEXT'
mode = 'MODE'  # one of: default, 2, r, s
symbols = {'!': 'exc', '?': 'ques', '#': 'pound', '@': 'at'}
result = []
idx = 0

for c in text:
    if c == ' ':
        result.append(' ')
    elif c.lower().isalpha() or c in symbols:
        key = symbols[c] if c in symbols else c.lower()
        if mode == '2':
            suffix = '2'
        elif mode == 'r':
            suffix = '' if random.random() < 0.5 else '2'
        elif mode == 's':
            suffix = '' if idx % 2 == 0 else '2'
        else:
            suffix = ''
        result.append(f':alphabet-{key}{suffix}:')
        idx += 1

print(''.join(result), end='')
" | pbcopy
```

Substitute `TEXT` with the lowercased input text and `MODE` with:
- No flag → `default`
- `--2` → `2`
- `--r` → `r`
- `--s` → `s`
