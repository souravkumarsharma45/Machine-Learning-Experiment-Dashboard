# Machine Learning Performance Dashboard

## Overview
A desktop-based Machine Learning Performance Dashboard developed using Tcl/Tk and Python. The application allows users to evaluate and compare multiple machine learning algorithms through performance metrics and graphical visualizations.

## Features
- Comparison of six machine learning algorithms.
- Model accuracy comparison.
- Precision, Recall and F1-score evaluation.
- Graphical representation of model performance.
- Pie chart visualization for algorithm comparison.
- CSV-based results storage and analysis.
- Interactive desktop interface using Tcl/Tk.

## Technologies Used
- Python 3.14
- Tcl/Tk
- Scikit-learn
- Pandas
- Matplotlib
- CSV

## Project Structure
```text
ML-Dashboard/
├── main.tcl
├── train_model.py
├── ml_results.csv
└── README.md
```

## How to Run

1. Install Python.
2. Install the required libraries:

```bash
pip install pandas scikit-learn matplotlib
```

3. Make sure Tcl/Tk is installed.
4. Run the Python model training script:

```bash
python train_model.py
```

5. Launch the dashboard using Tcl/Tk.

## Performance Metrics
The dashboard displays:
- Accuracy
- Precision
- Recall
- F1 Score

## Purpose
The project demonstrates the integration of Python-based machine learning evaluation with a Tcl/Tk graphical user interface to make model comparison easier and more interactive.

## Author
Sourav Kumar Sharma
