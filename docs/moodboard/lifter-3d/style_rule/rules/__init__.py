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


def slope(pair, muscle):
    """[value at muscle 0, value at muscle 4] -> value at this muscle"""
    return pair[0] + (pair[1] - pair[0]) * muscle / 4.0
