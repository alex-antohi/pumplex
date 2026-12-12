# traps/trap_fk.py: how a TRAP part follows the scapula (plain numpy, no bpy: engine/fk.py can import it). See TRAPS.md.
# A trap is SKINNED between two bones that fk.fk already gives: the chest (parts['chest']) and the shoulder block (parts['shoulder_cap_<side>']).
#   weight  w(p) = s(X) * t(Z)    s = 0 at the neck-side edge ... 1 at the shoulder-side edge (X), t = 0 at the bottom of the part (hidden overlap in the chest) ... 1 at the top (Z)
#   p'      = (1 - w) Mchest p_b + w Mcap p_b          p_b = p + (0, 0, hump)   hump = BUNCH * max(elevation, 0) / 6 * 4 s (1 - s) t
# Rest pose: both matrices are the identity and the hump is 0, so p' = p exactly.
import numpy as np
BUNCH = 1.5      # px the middle of the trap's top edge rises (on top of the stretch) at elevation 6: the bunching toward the ear
def weights(P, prm):
    """prm = (xn, xs, zb, zt) world X of the neck edge and of the shoulder edge, world Z of the bottom and the top of the weight ramp. Returns (w, s, t)."""
    xn, xs, zb, zt = prm
    s = np.clip((P[:, 0] - xn) / (xs - xn), 0.0, 1.0); t = np.clip((P[:, 2] - zb) / (zt - zb), 0.0, 1.0)
    return s * t, s, t
def skin(P, prm, Mc, Ms, e):
    w, s, t = weights(P, prm)
    Pb = P.copy(); Pb[:, 2] += BUNCH * max(e, 0.0) / 6.0 * 4.0 * s * (1.0 - s) * t
    H = np.c_[Pb, np.ones(len(P))]
    return (1.0 - w)[:, None] * (H @ Mc.T)[:, :3] + w[:, None] * (H @ Ms.T)[:, :3]
def deform(P, N, prm, Mc, Ms, e):
    """P (n,3) rest world vertices, N (n,3) rest normals, prm the weight ramp, Mc / Ms 4x4 world matrices (fk 'chest' / 'shoulder_cap_<side>'), e = scapula elevation px.
    Returns the posed vertices and normals (inverse transpose of the local Jacobian, central differences)."""
    f = lambda X: skin(X, prm, Mc, Ms, e)
    Q = f(P)
    if e == 0.0 and np.allclose(Mc, np.eye(4)) and np.allclose(Ms, np.eye(4)): return Q, N.copy()
    h = 1e-3; J = np.zeros((len(P), 3, 3))
    for i in range(3):
        d = np.zeros(3); d[i] = h; J[:, :, i] = (f(P + d) - f(P - d)) / (2 * h)
    n2 = np.einsum('nji,nj->ni', np.linalg.inv(J), N)
    return Q, n2 / np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-9)

# ---- the second bone of a trap: the scapula's slide (elevation, protraction) and a SHARE of its upward rotation ----
UR_SHARE = 0.4      # the shoulder block turns ur about the shoulder joint; a trap that took all of that sagged at its shoulder end (the inner top corner of the block dips as the outer end rises). It takes 0.4 of it.
S = np.diag([-1.0, 1.0, 1.0])
def _ry(a): c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def trap_bone(Mc, side, elevation, protraction, upward_rotation, J_scapula, share=None):
    """world matrix of the trap's shoulder-side bone = fk.fk's M[scapula] with the upward rotation scaled by `share`. Mc = fk 'chest' matrix (parts['chest']), J_scapula = the skeleton's scapula_<side> joint (rest world position)."""
    share = UR_SHARE if share is None else share
    R = _ry(np.radians(upward_rotation * share)); R = R if side == 'L' else S @ R @ S
    p = np.asarray(J_scapula, float); t = np.array([0.0, -protraction, elevation])
    M = np.eye(4); M[:3, :3] = R; M[:3, 3] = p - R @ p + t
    return Mc @ M

# ---- shoulder-blade parts (blade_L / blade_R: the back shell of the chest between the spine and the shoulder) ----
MEDIAL = 1.0        # px a blade slides toward the spine per unit of retraction (3 units = 3 px); protraction slides it away
CREASE = 2.5        # px the spine crease deepens at full retraction (protraction: 0.5 x that, the other way: the crease flattens)
BLADE_LIFT = 0.6    # share of the scapula's elevation the blade follows
BLADE_UR = 0.3      # share of the upward rotation, turned about the blade's own centre
BLADE_CENTRE = np.array([11.5, 0.0, -43.5])   # |X|, Y, Z of the blade's centre in world rest coordinates (picture col 11.5 from the axis, row 12)
def blade_bone(Mc, side, elevation, protraction, upward_rotation, centre=None):
    """world matrix of a blade's bone + the crease value c in [-1, 1] (1 = full retraction). Blade weights (static, per vertex): attributes blade_w, blade_g of the part."""
    sg = -1.0 if side == 'L' else 1.0                        # world side of the blade (L = -X)
    R = _ry(np.radians(upward_rotation * BLADE_UR)); R = R if side == 'L' else S @ R @ S
    bc = BLADE_CENTRE if centre is None else centre      # round 3: a body passes its own blade centre (joints json blades.centre); default = M04 constant
    cen = np.array([sg * bc[0], bc[1], bc[2]])
    t = np.array([-sg * MEDIAL * (-protraction), -protraction, BLADE_LIFT * elevation])    # retraction (negative value): X toward the spine, Y back
    M = np.eye(4); M[:3, :3] = R; M[:3, 3] = cen - R @ cen + t
    return Mc @ M, float(np.clip(-protraction / 3.0, -1.0, 1.0))
def blade_deform(P, w, g, Mc, Mb, c):
    """P (n,3) rest world vertices; w, g the part's blade_w / blade_g; Mc = chest matrix, Mb, c from blade_bone. Normals are left as at rest (the move is a slide plus a small tilt)."""
    H = np.c_[P, np.ones(len(P))]
    Q = (1.0 - w)[:, None] * (H @ Mc.T)[:, :3] + w[:, None] * (H @ Mb.T)[:, :3]
    dy = -(CREASE * c if c >= 0 else 0.5 * CREASE * c)        # world Y: toward the front (-Y) = a deeper crease
    return Q + np.outer(g * dy, Mc[:3, 1])
