"""One file per rule. Numbers measured on method 1 are in the *.json files beside the rules (made by ../measure/freeze.py)."""
import json
import os

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))


def numbers(name):
    with open(os.path.join(HERE, name + '.json'), encoding='utf-8') as fh:
        return json.load(fh)


def corners(table, muscle, fat):
    """table {"m0f0", "m4f0", "m0f4", "m4f4"} (numbers or arrays) -> bilinear in muscle and fat"""
    m, f = muscle / 4.0, fat / 4.0
    a = {k: np.asarray(v, float) for k, v in table.items()}
    return (a['m0f0'] * (1 - m) * (1 - f) + a['m4f0'] * m * (1 - f) + a['m0f4'] * (1 - m) * f + a['m4f4'] * m * f)


BELLY_FAST = {'M': 0.0, 'F': 0.68}           # women: rule 28: at fat 2 the soft part of the trunk has 67 percent of the way from lean to fat (method 1's F22). Men: a straight line, 50 percent (owner, 16 December 2026: M22 "looks more fat than muscle 2 fat 2")
BELLY_ROWS = {'M': (67, 73, 83, 88), 'F': (72, 78, 93, 98)}       # method 1's rows: the rule starts, is full from, is full to, ends


def belly_fat(sex, fat, row):
    """rule 28: the fat number (0..4) to blend the trunk with at method 1's height `row`: the belly grows fast with the first fat; 0 and 4 stay 0 and 4"""
    f = fat / 4.0
    return 4 * (f + BELLY_FAST[sex] * float(np.interp(row, BELLY_ROWS[sex], (0, 1, 1, 0))) * f * (1 - f))


def slope(pair, muscle):
    """[value at muscle 0, value at muscle 4] -> value at this muscle"""
    return pair[0] + (pair[1] - pair[0]) * muscle / 4.0
