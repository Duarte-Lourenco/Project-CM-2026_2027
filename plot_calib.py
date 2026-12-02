"""Gráfico da calibração: RSSI médio (± desvio-padrão) por distância.
Uso: python3 plot_calib.py calib_XXXX.csv
"""
import sys
import pandas as pd
import matplotlib.pyplot as plt

df = pd.read_csv(sys.argv[1]).dropna(subset=["signal_dbm"])
g = df.groupby("dist_m").agg(
    rssi=("signal_dbm", "mean"), sd=("signal_dbm", "std"),
    tx=("tx_bitrate_mbps", "mean"), n=("signal_dbm", "count"),
).reset_index()
print(g.round(1).to_string(index=False))

def primeira_dist(limite):
    abaixo = g[g.rssi <= limite]
    return abaixo.dist_m.iloc[0] if len(abaixo) else None

print(f"\nd_bom   (RSSI <= -65 dBm): {primeira_dist(-65)} m")
print(f"d_fraco (RSSI <= -75 dBm): {primeira_dist(-75)} m")

fig, ax = plt.subplots(figsize=(8, 4.5))
ax.errorbar(g.dist_m, g.rssi, yerr=g.sd, marker="o", capsize=3)
for y, txt in [(-65, "d_bom (-65 dBm)"), (-75, "d_fraco (-75 dBm)")]:
    ax.axhline(y, ls="--", lw=1, color="gray")
    ax.text(g.dist_m.max(), y + 0.8, txt, ha="right", fontsize=9, color="gray")
ax.set_xlabel("Distância ao router (m)")
ax.set_ylabel("RSSI (dBm)")
ax.set_title("Calibração do router")
ax.grid(alpha=0.3)
fig.tight_layout()
out = sys.argv[1].replace(".csv", ".png")
fig.savefig(out, dpi=150)
print(f"Gráfico guardado em {out}")
