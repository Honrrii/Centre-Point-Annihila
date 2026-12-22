# Writes the saved face fit as the files the later steps read
import os

import numpy as np

d = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "head_fit.npz"))
np.save("b0.npy", d["base"].astype(float))
np.save("mir.npy", d["mirror"])
np.savez("fitB.npz", **{k: d["fit_" + k].astype(float) for k in ("v", "c1", "c2", "foc", "D", "w")})
np.savez("head1.npz", v=d["head"].astype(float), lift=float(d["lift"]))
