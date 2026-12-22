"""Liora's body and head in her rest pose -> shape.npz (V: figure, V0: head frame)."""
import numpy as np

from heads import blend, canonical, joint, liora, macro, register, ss, v

HEAD = 1.16  # heads run a little large, as in painted heroes

U = liora()
M = "macrodetails/"
YOUNG = M + "universal-female-young-"
body = blend(
    {
        # athletic, lean, long in the leg
        YOUNG + "maxmuscle-averageweight": 0.45,
        YOUNG + "averagemuscle-minweight": 0.25,
        YOUNG + "averagemuscle-averageweight": -0.70,
        "torso/measure-waist-circ-decr": 0.5,
        "torso/measure-shoulder-dist-incr": 0.10,
        "legs/upperlegs-height-incr": 0.6,
        "legs/lowerlegs-height-incr": 0.6,
    }
)
V0 = register(U, HEAD)
B = U + body
# The neck carries the head: body below the collar, head frame above the chin.
hang = np.array([0, joint(B, "neck")[1] - joint(U, "neck")[1] - 0.15, 0])
t = (ss(5.05, 6.05, U[:, 1] + 0.30 * (U[:, 2] < 0.5)) * (np.abs(U[:, 0]) < 1.6))[:, None]
V = B * (1 - t) + (V0 + hang) * t
np.savez("shape.npz", V=V, V0=V0, rig=hang, N=canonical(), scale=HEAD / 1.085)
