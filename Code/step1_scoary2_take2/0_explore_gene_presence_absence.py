import os
import pandas as pd

path = '/data/users/aikiror/AMR/Code/files/gene_presence_absence.csv'

OUT_DIR = "/data/users/aikiror/AMR/Code/step1_scoary2_take2/output/0_explore_gene_presence_absence"
CLEAN_FILE  = os.path.join(OUT_DIR, "gene_presence_absence_cleaned.csv")
BINARY_FILE = os.path.join(OUT_DIR, "gene_presence_absence_binary.csv")

os.makedirs(OUT_DIR, exist_ok=True)

# how scoary2 reads it
df = pd.read_csv(path, index_col=0)

# where are the NaNs?
bad = df.isna()
print("columns affected:", bad.any(axis=0)[lambda s: s].index.tolist())
print("n rows affected:", bad.any(axis=1).sum())
print(df[bad.any(axis=1)].head(20))

# what was literally in the file at those positions
raw = pd.read_csv(path, index_col=0, keep_default_na=False, dtype=str)
print(raw[bad.any(axis=1)].head(20))

# keep only the 19 isolate columns — adjust the list to your actual sample names
isolate_cols = [c for c in raw.columns if c not in [
    'Non-unique Gene name', 'Annotation', 'No. isolates', 'No. sequences',
    'Avg sequences per isolate', 'Genome Fragment', 'Order within Fragment',
    'Accessory Fragment', 'Accessory Order with Fragment', 'QC',
    'Min group size nuc', 'Max group size nuc', 'Avg group size nuc'
]]

clean = raw[isolate_cols]
clean.to_csv(CLEAN_FILE, index=True)

# ---- binarise: any non-empty cell = gene present = 1 ----
# .str.strip() first so a cell holding only whitespace counts as absent
binary = (clean.apply(lambda col: col.str.strip()) != "").astype(int)

# ---- checks ----
print("\n--- binarisation checks ---")
print("shape (genes x isolates):", binary.shape)
print("isolate columns kept:", list(binary.columns))

# cross-check against Roary's own per-gene count
if "No. isolates" in raw.columns:
    expected = raw.loc[binary.index, "No. isolates"].astype(int)
    mismatch = binary.sum(axis=1) != expected
    print(f"genes disagreeing with Roary's 'No. isolates': {mismatch.sum()}")
    if mismatch.any():
        print(binary[mismatch].head())

print("\ngenes per isolate:")
print(binary.sum(axis=0))

print("\ngenes present in zero isolates:", int((binary.sum(axis=1) == 0).sum()))
print("core genes (present in all):", int((binary.sum(axis=1) == binary.shape[1]).sum()))

assert not binary.isna().values.any(), "binary matrix still contains NaN"

binary.to_csv(BINARY_FILE, index=True)
print(f"\nwrote {BINARY_FILE}")