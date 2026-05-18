package require Gtk4Tcl

set win [gcl::window -title "Convenience Markup Test" -width 400 -height 600]
set box [gcl::vBox]
$win add $box

set txt [gcl::text -useMarkup 1]
set scr [gcl::scrolledWindow]
$scr add $txt
$box add $scr -expand 1 -fill 1

# Insert text with various tags
$txt insertMarkup "<h1>Title H1</h1>" end
$txt insert "\n" end
$txt insertMarkup "<h2>Title H2</h2>" end
$txt insert "\n" end
$txt insertMarkup "<b>Bold</b> and <i>Italic</i> and <u>Underline</u> and <s>Strike</s>" end
$txt insert "\n\n" end
$txt insertMarkup "<span color='red'>Red Text</span> and <span color='blue'>Blue Text</span>" end
$txt insert "\n" end
$txt insertMarkup "<span background='yellow'>Yellow Background</span>" end
$txt insert "\n" end
$txt insertMarkup "<span size='xx-large'>XX-Large</span> <span size='xx-small'>XX-Small</span>" end
$txt insert "\n" end
$txt insertMarkup "<span weight='heavy'>Heavy Weight</span>" end
$txt insert "\n" end
$txt insertMarkup "<span underline='double'>Double Underline</span>" end
$txt insert "\n" end
$txt insertMarkup "<span underline='error' underline_color='red'>Error Underline</span>" end
$txt insert "\n\n" end
$txt insertMarkup "<sub>Subscript</sub> Normal <sup>Superscript</sup>" end
$txt insert "\n" end
$txt insertMarkup "<note>This is a note tag</note>" end

set btn [gcl::button -text "Get Markup" -onClicked {
    set m [$txt getMarkup]
    puts "--- MARKUP START ---"
    puts $m
    puts "--- MARKUP END ---"
}]
$box add $btn

$win show
gcl::mainLoop
