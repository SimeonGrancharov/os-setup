#!/usr/bin/env python3
import random
import subprocess
import sys

symbols = {'!': 'exc', '?': 'ques', '#': 'pound', '@': 'at'}

def emojify(text, mode='default'):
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
    return ''.join(result)

def main():
    args = sys.argv[1:]
    mode = 'default'

    if args and args[0] in ('--2', '--r', '--s'):
        mode = args[0][2:]
        args = args[1:]

    text = ' '.join(args).lower()
    if not text:
        print('Usage: emojify [--2|--r|--s] <text>')
        sys.exit(1)

    output = emojify(text, mode)
    subprocess.run(['pbcopy'], input=output.encode(), check=True)
    print('Successfully copied to clipboard!')

if __name__ == '__main__':
    main()
