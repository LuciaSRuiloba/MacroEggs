# EggQuant
This ImageJ macro semi-automates egg analysis in stereoscope images. It measures area, max/min diameter, and circularity, classifies eggs as whole, broken, or half, and saves annotated images, ROI sets, and results. Optionally, it quantifies lipid droplets selected with the wand tool for detailed morphometric studies.

✨ Features
Egg Detection & Measurement

Automatic segmentation using thresholding + morphological operations.
Manual correction mode for difficult images.

Classification into:

Whole eggs
Broken eggs
Half eggs

Measurements extracted:

Area
Maximum diameter (Feret)
Minimum diameter (MinFeret)
Circularity

Results saved in .xls text‑table format.
ROI sets saved in .zip for reproducibility.
Annotated images saved as .tif.

🟡 Lipid Droplet Quantification (optional)

Manual selection of droplets using the Wand tool.
Configurable droplet size range.
Saves droplet measurements and annotated images.

📁 Input Requirements

A folder containing microscopy images.
Supported extensions are user‑defined (default: .tif).
Images may be calibrated; otherwise, scale can be manually set.

📤 Output
For each image:

sample_eggs.xls — Egg measurements
sample_whole.zip, sample_broken.zip, sample_half.zip — ROI sets
sample_eggs.tif — Annotated eggs
If droplet measurement is enabled:
sample_drops.xls
sample_ED.tif
sample_ED.zip

All outputs are saved in a timestamped folder:
Results__YYYY-MM-DD_at_HH.MM/


🛠 How to Use

Open ImageJ or Fiji.
Load the macro:
Plugins → Macros → Run…
Choose the input directory.
Enter analysis parameters:

Minimum egg area
File extensions
Calibration
Wand tolerance 

Review segmented eggs; refine manually if needed.
Confirm classification (whole / broken / half eggs).
Optionally measure droplets.
Find results in the generated Results__* folder.


📜 License
MIT License — free to use, modify, and share.
