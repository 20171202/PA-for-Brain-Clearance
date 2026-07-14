# PA-for-Brain-Clearance

![Status](https://img.shields.io/badge/Status-Under%20Review-orange)
![Data](https://img.shields.io/badge/Data-Pending_Publication-blue)

**Note:** This repository is currently under construction. The full dataset, training weights, and analysis scripts will be made publicly available upon the publication of our manuscript to protect unpublished core data.

## Overview
This repository contains the official code and data for the upcoming paper:
**"Photoacoustic imaging reveals region-dependent anisotropic transport underlying brain clearance"**

Our study employs a high-resolution, non-invasive whole-brain photoacoustic imaging system to investigate parenchymal tracer transport in the mouse brain. We demonstrate that brain waste clearance is profoundly heterogeneous and region-dependent, and that sleep-mediated modulation of transport is closely tied to local tissue anisotropy.

## Repository Structure (Planned)
Once the manuscript is accepted, the repository will be populated with the following components:

```text
├── code/
│   ├── reconstruction/   # D-STAR (Diffusion-Based Sparse Tomographic Angular Recovery) models
│   ├── unmixing/         # Model-based eigen spectrum unmixing algorithm
│   └── analysis/         # Spatial anisotropy and clearance quantification scripts
├── data/
│   ├── phantom/          # Validation data from agarose phantom experiments
│   └── in_vivo/          # Registered volumetric time-series (SS, HPF, VP regions)
├── docs/                 # Detailed usage instructions
└── README.md
```

## Methodological Highlights
The codebase will include implementations for the following key methodologies introduced in the paper:
*   **Whole-Brain Photoacoustic Imaging:** Tools to process the spatiotemporal evolution of CF790-Dextran tracer.
*   **D-STAR Reconstruction:** A Conditional Diffusion Probabilistic Model (DDPM) optimized for sparse-angle photoacoustic image recovery.
*   **Spectral Unmixing:** A physical-model-based unmixing strategy simulating light transport to isolate dye signals from hemoglobin and background tissue.
*   **Fractional Anisotropy Mapping:** Quantification of clearance patterns using eigen-decomposition of tracer covariance matrices over time.

## Requirements (Preliminary)
The upcoming code release will depend on:
*   Python 3.8+ (PyTorch for D-STAR model training and inference)
*   MATLAB (for data registration GUI and legacy unmixing scripts)

## Contact
For early access requests or questions regarding the methodology, please refer to the corresponding author details provided in the manuscript.

## License
This project will be licensed under the [MIT License](LICENSE) - details will be finalized upon publication.
