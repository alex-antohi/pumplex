"""What the trunk and arm tests share (rules 15 and 16): where method 1's heights lie on a finished body, and how one row is measured."""
import numpy as np

from .common import cubes

TRUNK_AT = (74, 80, 86, 92, 97)            # method 1 heights (cubes above the floor): the belt, then up to just under the shoulder joint; 'top' is the row under it
HOLDOUT = (71, 77, 83, 89, 95)             # rows between the samples: the fit does not use them
ARM_AT = (82, 88, 94, 97)                   # the upper arm, from just above the elbow (79) to just under the shoulder joint
BELT_M1, CHEST_M1, NECK_M1 = 74.5, 85.0, 107.5


def place(b, h, shoulder_m1):
    """the row (cubes above the floor) of the finished body at method 1's height h: placed between the belt, chest, shoulder and neck joints"""
    j = b['joints']
    mine = [0.0] + [j[n][2] + 142 for n in ('j_belt', 'j_chest', 'shoulder_L', 'neck')]
    return int(np.floor(np.interp(h, [0, BELT_M1, CHEST_M1, shoulder_m1, NECK_M1], mine)))


def trunk_row(b, h, shoulder_m1):
    """(width, depth, front share of the depth) of the trunk at method 1's height h"""
    c = cubes(b, 'trunk')
    c = c[c[:, 2] == place(b, h, shoulder_m1) - 142]
    width, depth = int(np.ptp(c[:, 0])) + 1, int(np.ptp(c[:, 1])) + 1
    return width, depth, float(-c[:, 1].min() / depth)


def arm_row(b, h, shoulder_m1):
    """(width, depth, outer edge x of the left arm in cubes from the middle) of the upper arm at method 1's height h"""
    c = cubes(b, 'upper_arm_L')
    c = c[c[:, 2] == place(b, h, shoulder_m1) - 142]
    return int(np.ptp(c[:, 0])) + 1, int(np.ptp(c[:, 1])) + 1, int(-c[:, 0].min())
