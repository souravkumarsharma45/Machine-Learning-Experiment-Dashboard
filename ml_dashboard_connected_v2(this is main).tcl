package require Tk

# Move to the folder where this Tcl file is saved.
set projectFolder [file dirname [file normalize [info script]]]
cd $projectFolder

wm title . "ML Experiment Dashboard"
wm geometry . 1080x760
wm minsize . 900 650
. configure -background "#f3f6fb"
wm minsize . 820 560

ttk::style theme use clam
ttk::style configure TLabel -font {{Segoe UI} 10}
ttk::style configure Title.TLabel -font {{Segoe UI} 20 bold}
ttk::style configure TButton -font {{Segoe UI} 10} -padding 7
ttk::style configure Treeview \
    -font {{Segoe UI} 10} \
    -rowheight 32 \
    -background white \
    -fieldbackground white \
    -foreground "#243247"

ttk::style configure Treeview.Heading \
    -font {{Segoe UI} 10 bold} \
    -background "#e8eef6" \
    -foreground "#243247" \
    -padding 9

set bestText "Not run yet"
set bestAccuracy "—"
set countText "0"
set statusText "Ready. Click Run ML Experiments."
set modelResults {}

proc set_status {message} {
    global statusText
    set statusText $message
    .status configure -text $message
    update
}

proc clear_results_table {} {
    .results delete [.results children {}]
}

proc number_as_percent {value} {
    set value [string trim $value " \t\r\n\"%"]
    if {![string is double -strict $value]} {
        return ""
    }
    set value [expr {double($value)}]
    if {$value <= 1.0} {
        set value [expr {$value * 100.0}]
    }
    return $value
}


proc draw_accuracy_chart {} {
    global modelResults

    set canvas .chart
    $canvas delete all

    set canvasWidth [winfo width $canvas]
    if {$canvasWidth < 350} {
        set canvasWidth 500
    }

    # Calculate average performance
    set totalAccuracy 0
    set totalPrecision 0
    set totalRecall 0
    set count [llength $modelResults]

    foreach result $modelResults {
        set totalAccuracy [expr {$totalAccuracy + [lindex $result 1]}]
        set totalPrecision [expr {$totalPrecision + [lindex $result 2]}]
        set totalRecall [expr {$totalRecall + [lindex $result 3]}]
    }

    if {$count == 0} {
        return
    }

    set avgAccuracy [expr {$totalAccuracy / double($count)}]
    set avgPrecision [expr {$totalPrecision / double($count)}]
    set avgRecall [expr {$totalRecall / double($count)}]

    $canvas create text 12 12 -anchor nw \
        -text "Overall Model Performance" \
        -font {{Segoe UI} 12 bold} -fill "#14243a"

    # Draw three doughnut charts
    set values [list $avgAccuracy $avgPrecision $avgRecall]
    set labels [list "Avg Accuracy" "Avg Precision" "Avg Recall"]

    set centers [list \
        [expr {$canvasWidth / 6}] \
        [expr {$canvasWidth / 2}] \
        [expr {5 * $canvasWidth / 6}]]

    for {set i 0} {$i < 3} {incr i} {
        set value [lindex $values $i]
        set label [lindex $labels $i]
        set cx [lindex $centers $i]
        set cy 82
        set radius 32

        $canvas create oval \
            [expr {$cx-$radius}] [expr {$cy-$radius}] \
            [expr {$cx+$radius}] [expr {$cy+$radius}] \
            -fill "#e8edf4" -outline ""

        $canvas create arc \
            [expr {$cx-$radius}] [expr {$cy-$radius}] \
            [expr {$cx+$radius}] [expr {$cy+$radius}] \
            -start 90 -extent [expr {-$value * 3.6}] \
            -style pieslice -fill "#397fbd" -outline ""

        $canvas create oval \
            [expr {$cx-21}] [expr {$cy-21}] \
            [expr {$cx+21}] [expr {$cy+21}] \
            -fill white -outline white

        $canvas create text $cx $cy \
            -text [format "%.1f%%" $value] \
            -font {{Segoe UI} 9 bold} -fill "#14243a"

        $canvas create text $cx 128 \
            -text $label \
            -font {{Segoe UI} 8 bold} -fill "#526176"
    }

    # Draw accuracy comparison bars
    $canvas create text 12 165 -anchor nw \
        -text "Algorithm Accuracy Comparison" \
        -font {{Segoe UI} 11 bold} -fill "#14243a"

    set labelX 125
    set barStart 135
    set barEnd [expr {$canvasWidth - 50}]
    set barWidth [expr {$barEnd - $barStart}]

    set y 195

    foreach result $modelResults {
        set model [lindex $result 0]
        set accuracy [lindex $result 1]
        set barLength [expr {$barWidth * $accuracy / 100.0}]

        $canvas create text $labelX [expr {$y+9}] \
            -anchor e -text $model \
            -font {{Segoe UI} 8} -fill "#243247"

        $canvas create rectangle $barStart $y \
            $barEnd [expr {$y+18}] \
            -fill "#e8edf2" -outline ""

        $canvas create rectangle $barStart $y \
            [expr {$barStart+$barLength}] [expr {$y+18}] \
            -fill "#397fbd" -outline ""

        $canvas create text [expr {$barEnd+5}] [expr {$y+9}] \
            -anchor w -text [format "%.1f%%" $accuracy] \
            -font {{Segoe UI} 8 bold} -fill "#14243a"

        incr y 34
    }

    $canvas configure -scrollregion \
        [list 0 0 $canvasWidth [expr {$y+15}]]
}


proc read_experiment_results {} {
    global modelResults bestText bestAccuracy countText

    set csvFile [file join $::projectFolder "ml_results.csv"]
    if {![file exists $csvFile]} {
        error "The file ml_results.csv was not found in the project folder."
    }

    set fileHandle [open $csvFile r]
    set csvText [read $fileHandle]
    close $fileHandle

    set csvLines [split [string trim $csvText] "\n"]
    if {[llength $csvLines] < 2} {
        error "The results CSV does not contain any model results."
    }

    set header [split [string trim [lindex $csvLines 0] "\r"] ","]
    set algorithmColumn -1
    set accuracyColumn -1
    set precisionColumn -1
    set recallColumn -1
    set f1Column -1

    set columnNumber 0
    foreach columnName $header {
        set columnName [string tolower [string trim $columnName " \r\""]]
        if {$columnName eq "algorithm"} {set algorithmColumn $columnNumber}
        if {$columnName eq "accuracy"} {set accuracyColumn $columnNumber}
        if {$columnName eq "precision"} {set precisionColumn $columnNumber}
        if {$columnName eq "recall"} {set recallColumn $columnNumber}
        if {$columnName eq "f1" || $columnName eq "f1_score" || $columnName eq "f1 score"} {set f1Column $columnNumber}
        incr columnNumber
    }

    if {$algorithmColumn < 0 || $accuracyColumn < 0 ||
        $precisionColumn < 0 || $recallColumn < 0 || $f1Column < 0} {
        error "CSV headers must include Algorithm, Accuracy, Precision, Recall and F1."
    }

    set modelResults {}
    set bestModel ""
    set highestAccuracy -1

    foreach csvLine [lrange $csvLines 1 end] {
        set csvLine [string trim $csvLine "\r"]
        if {$csvLine eq ""} {
            continue
        }

        set fields [split $csvLine ","]
        set requiredIndex [expr {max($algorithmColumn, $accuracyColumn, $precisionColumn, $recallColumn, $f1Column)}]
        if {[llength $fields] <= $requiredIndex} {
            continue
        }

        set modelName [string trim [lindex $fields $algorithmColumn] " \r\""]
        set accuracy [number_as_percent [lindex $fields $accuracyColumn]]
        set precision [number_as_percent [lindex $fields $precisionColumn]]
        set recall [number_as_percent [lindex $fields $recallColumn]]
        set f1score [number_as_percent [lindex $fields $f1Column]]

        if {$modelName eq "" || $accuracy eq "" || $precision eq "" ||
            $recall eq "" || $f1score eq ""} {
            continue
        }

        lappend modelResults [list $modelName $accuracy $precision $recall $f1score]

        .results insert {} end -values [list $modelName \
            [format "%.2f%%" $accuracy] \
            [format "%.2f%%" $precision] \
            [format "%.2f%%" $recall] \
            [format "%.2f%%" $f1score]]

        if {$accuracy > $highestAccuracy} {
            set highestAccuracy $accuracy
            set bestModel $modelName
        }
    }

    if {[llength $modelResults] == 0} {
        error "No valid model rows could be read from ml_results.csv."
    }

    set bestText $bestModel
    set bestAccuracy [format "%.2f%%" $highestAccuracy]
    set countText [llength $modelResults]
    draw_accuracy_chart
}

proc run_ml_experiments {} {
    .runButton configure -state disabled
    set_status "Training models with Python. Please wait..."

    set runCode [catch {exec python train_model.py 2>@1} runOutput]
    .runButton configure -state normal

    if {$runCode != 0} {
        set_status "Python training did not complete."
        tk_messageBox -icon error -title "Python error" \
            -message "Python could not run train_model.py.\n\n$runOutput\n\nMake sure train_model.py and iris_training_dataset.csv are in this folder."
        return
    }

    clear_results_table
    set loadCode [catch {read_experiment_results} loadMessage]

    if {$loadCode != 0} {
        set_status "Training finished, but the results could not be displayed."
        tk_messageBox -icon error -title "Results error" -message $loadMessage
        return
    }

    set_status "Training completed. The latest model results are displayed."
}

proc load_saved_results {} {
    clear_results_table
    set loadCode [catch {read_experiment_results} loadMessage]

    if {$loadCode != 0} {
        tk_messageBox -icon error -title "Cannot load results" -message $loadMessage
        set_status "No saved results loaded."
    } else {
        set_status "Saved experiment results loaded successfully."
    }
}

proc export_csv_results {} {
    set sourceFile [file join $::projectFolder "ml_results.csv"]

    if {![file exists $sourceFile]} {
        tk_messageBox -icon warning -title "No results" \
            -message "Run the ML experiments first."
        return
    }

    set targetFile [tk_getSaveFile -defaultextension ".csv" \
        -initialfile "ml_experiment_results.csv" \
        -filetypes {{{CSV files} {.csv}} {{All files} *}}]

    if {$targetFile eq ""} {
        return
    }

    if {[catch {file copy -force $sourceFile $targetFile} copyError]} {
        tk_messageBox -icon error -title "Export error" -message $copyError
    } else {
        set_status "CSV results exported successfully."
        tk_messageBox -icon info -title "Export complete" \
            -message "Your results have been saved."
    }
}

# Page heading
# Page heading
ttk::frame .header -padding {25 22}

label .header.title \
    -text "Machine Learning Dashboard" \
    -font {{Segoe UI} 21 bold} \
    -bg "#f3f6fb" \
    -fg "#14243a"

label .header.subtitle \
    -text "Experiment Tracking | Model Evaluation | Performance Analysis" \
    -font {{Segoe UI} 10} \
    -bg "#f3f6fb" \
    -fg "#66758a"

pack .header.title -anchor w
pack .header.subtitle -anchor w -pady {5 0}
pack .header -fill x

# Summary section
ttk::frame .summary -padding {15 12}

ttk::frame .summary.best -padding 10 -relief solid -borderwidth 1
ttk::label .summary.best.caption -text "Best algorithm"
ttk::label .summary.best.value -textvariable bestText -font {{Segoe UI} 14 bold}
pack .summary.best.caption -anchor w
pack .summary.best.value -anchor w -pady {5 0}
pack .summary.best -side left -fill both -expand 1 -padx 5

ttk::frame .summary.accuracy -padding 10 -relief solid -borderwidth 1
ttk::label .summary.accuracy.caption -text "Best accuracy"
ttk::label .summary.accuracy.value -textvariable bestAccuracy -font {{Segoe UI} 14 bold}
pack .summary.accuracy.caption -anchor w
pack .summary.accuracy.value -anchor w -pady {5 0}
pack .summary.accuracy -side left -fill both -expand 1 -padx 5

ttk::frame .summary.total -padding 10 -relief solid -borderwidth 1
ttk::label .summary.total.caption -text "Models trained"
ttk::label .summary.total.value -textvariable countText -font {{Segoe UI} 14 bold}
pack .summary.total.caption -anchor w
pack .summary.total.value -anchor w -pady {5 0}
pack .summary.total -side left -fill both -expand 1 -padx 5

pack .summary -fill x

# Results table
ttk::label .tableTitle -text "Experiment results" -font {{Segoe UI} 12 bold}
pack .tableTitle -anchor w -padx 20 -pady {5 7}

ttk::frame .tableArea -padding {20 0 20 8}
ttk::treeview .results -columns {algorithm accuracy precision recall f1} \
    -show headings -height 6

.results heading algorithm -text "Algorithm"
.results heading accuracy -text "Accuracy"
.results heading precision -text "Precision"
.results heading recall -text "Recall"
.results heading f1 -text "F1 Score"

.results column algorithm -width 260 -anchor w
.results column accuracy -width 130 -anchor center
.results column precision -width 130 -anchor center
.results column recall -width 130 -anchor center
.results column f1 -width 130 -anchor center

ttk::scrollbar .tableArea.scrollbar -orient vertical -command {.results yview}
.results configure -yscrollcommand {.tableArea.scrollbar set}
pack .tableArea.scrollbar -side right -fill y
pack .results -side left -fill both -expand 1
pack .tableArea -fill both -expand 1

# Accuracy chart
ttk::label .chartTitle -text "Model performance" -font {{Segoe UI} 12 bold}
pack .chartTitle -anchor w -padx 20 -pady {8 5}

canvas .chart -width 500 -height 420 \
    -background white \
    -highlightthickness 1 \
    -highlightbackground "#dce4ee"

pack .chart -fill both -expand 1

# Action buttons
ttk::frame .buttonArea -padding {20 8}
ttk::button .runButton -text "Run ML Experiments" -command run_ml_experiments
ttk::button .loadButton -text "Load Saved Results" -command load_saved_results
ttk::button .exportButton -text "Export CSV" -command export_csv_results

pack .runButton .loadButton .exportButton -side left -padx {0 10}
pack .buttonArea -fill x

# Status message
ttk::label .status -textvariable statusText -anchor w -padding {18 9}
pack .status -side bottom -fill x

bind .chart <Configure> {
    if {[llength $modelResults] > 0} {
        after 100 draw_accuracy_chart
    }
}

# Display saved results automatically, if available.
if {[file exists [file join $projectFolder "ml_results.csv"]]} {
    if {[catch {read_experiment_results} startupMessage]} {
        set_status "Ready. Click Run ML Experiments to start."
    } else {
        set_status "Saved results loaded. Click Run ML Experiments to train again."
    }
}
