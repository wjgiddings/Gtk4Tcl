{
  "metadata": {
    "version": "1.2.6",
    "REF": "Gtk4Tcl_Full_Spec_v1.2.6"
  },
  "WIDGETS": {
    "window": {
      "cmd": "gcl::window",
      "props": {
        "-title": "str",
        "-width": "int",
        "-height": "int",
        "-resizable": "bool",
        "-modal": "bool",
        "-decorated": "bool",
        "-deletable": "bool",
        "-iconName": "str",
        "-maximized": "bool",
        "-fullscreen": "bool",
        "-transient": "wdg",
        "-hideOnClose": "bool",
        "-headerBar": "wdg",
        "-child": "wdg",
        "-x": "str",
        "-y": "str",
        "-defaultWidth": "int",
        "-defaultHeight": "int",
        "-defaultSize": "str",
        "-destroyWithParent": "str",
        "-handleMenubarAccel": "str",
        "-focusVisible": "str",
        "-onDestroy": "script",
        "-onClose": "script",
        "-onRealize": "script",
        "-onMap": "script",
        "-onUnmap": "script",
        "-geometry": "str",
        "-onDelete": "script",
        "-onShow": "script",
        "-hasToplevelFocus": "bool",
        "-screen": "str",
        "-setSize": "str",
        "-monitor": "str",
        "-titlebar": "str",
        "-useHeaderBar": "bool"
      },
      "signals": [
        "close-request",
        "destroy",
        "realize",
        "map",
        "unmap"
      ],
      "cmds": [
        "maximize",
        "unmaximize",
        "fullscreen",
        "unfullscreen",
        "minimize",
        "present",
        "center",
        "defaultSize",
        "moveToMonitor",
        "close",
        "iconify",
        "beep",
        "centre",
        "remove",
        "setFocus",
        "set_transient_for"
      ]
    },
    "button": {
      "cmd": "gcl::button",
      "props": {
        "-text": "str",
        "-iconName": "str",
        "-useUnderline": "bool",
        "-onClicked": "script",
        "-label": "str",
        "-align": "str",
        "-hasFrame": "bool",
        "-canShrink": "bool",
        "-child": "wdg",
        "-pixelSize": "int"
      },
      "signals": [
        "clicked"
      ],
      "cmds": [
        "clicked"
      ]
    },
    "checkButton": {
      "cmd": "gcl::checkButton",
      "props": {
        "-text": "str",
        "-active": "bool",
        "-variable": "var",
        "-onToggled": "script",
        "-label": "str",
        "-useUnderline": "bool",
        "-inconsistent": "str",
        "-drawIndicator": "bool",
        "-group": "str",
        "-widthGroup": "str",
        "-heightGroup": "str",
        "-activeBackgroundColor": "bool",
        "-normalBackgroundColor": "str",
        "-prelightBackgroundColor": "str",
        "-baseFont": "str",
        "-onValue": "script",
        "-offValue": "str",
        "-value": "double",
        "-onButtonPress": "script",
        "-onButtonRelease": "script",
        "-onPopupMenu": "script"
      },
      "signals": [
        "toggled",
        "button-press-event",
        "button-release-event",
        "popup-menu"
      ]
    },
    "toggleButton": {
      "cmd": "gcl::toggleButton",
      "props": {
        "-text": "str",
        "-active": "bool",
        "-variable": "var",
        "-onToggled": "script",
        "-iconName": "str",
        "-onValue": "script",
        "-offValue": "str",
        "-value": "double"
      },
      "signals": [
        "toggled"
      ]
    },
    "menuButton": {
      "cmd": "gcl::menuButton",
      "props": {
        "-label": "str",
        "-iconName": "str",
        "-popover": "wdg",
        "-direction": "enum",
        "-model": "obj",
        "-hasFrame": "bool",
        "-hasArrow": "bool"
      },
      "signals": []
    },
    "linkButton": {
      "cmd": "gcl::linkButton",
      "props": {
        "-uri": "str",
        "-label": "str",
        "-text": "str"
      },
      "signals": []
    },
    "label": {
      "cmd": "gcl::label",
      "props": {
        "-text": "str",
        "-variable": "var",
        "-useMarkup": "bool",
        "-useMarkdown": "bool",
        "-wrap": "bool",
        "-justify": "enum",
        "-selectable": "bool",
        "-lines": "int",
        "-xalign": "float",
        "-yalign": "float",
        "-markup": "str",
        "-angle": "float",
        "-label": "str",
        "-wrapMode": "enum",
        "-align": "str",
        "-useUnderline": "bool",
        "-mnemonicWidget": "str",
        "-naturalWrapMode": "str",
        "-extraMenu": "str",
        "-ellipsize": "str",
        "-maxWidthChars": "str"
      },
      "cmds": [
        "set",
        "get"
      ],
      "signals": []
    },
    "entry": {
      "cmd": "gcl::entry",
      "props": {
        "-text": "str",
        "-variable": "var",
        "-placeholder": "str",
        "-editable": "bool",
        "-visibility": "bool",
        "-onActivate": "script",
        "-onChanged": "script",
        "-maxLength": "str",
        "-activatesDefault": "str",
        "-inputPurpose": "str",
        "-inputHints": "str",
        "-primaryIcon": "str",
        "-secondaryIcon": "str",
        "-primaryIconActivatable": "str",
        "-secondaryIconActivatable": "str",
        "-primaryIconTooltip": "str",
        "-secondaryIconTooltip": "str",
        "-onIconPress": "script",
        "-onIconRelease": "script"
      },
      "signals": [
        "activate",
        "changed",
        "icon-press",
        "icon-release"
      ],
      "cmds": [
        "insert",
        "clear",
        "get",
        "set"
      ]
    },
    "searchEntry": {
      "cmd": "gcl::searchEntry",
      "props": {
        "-placeholder": "str",
        "-onChanged": "script",
        "-onActivate": "script",
        "-text": "str",
        "-onSearchChanged": "script",
        "-variable": "var"
      },
      "signals": [
        "search-changed",
        "activate"
      ]
    },
    "passwordEntry": {
      "cmd": "gcl::passwordEntry",
      "props": {
        "-showPeekIcon": "bool",
        "-peek": "str",
        "-icon": "str",
        "-onActivate": "script",
        "-onChanged": "script"
      },
      "signals": [
        "activate",
        "changed"
      ]
    },
    "editableLabel": {
      "cmd": "gcl::editableLabel",
      "props": {
        "-text": "str",
        "-editing": "bool"
      },
      "cmds": [
        "configure",
        "cget"
      ],
      "signals": []
    },
    "box": {
      "cmd": "gcl::box",
      "props": {
        "-orientation": "enum",
        "-spacing": "int",
        "-homogeneous": "bool",
        "-baselinePosition": "str"
      },
      "cmds": [
        "prepend",
        "baseline"
      ],
      "signals": []
    },
    "centerBox": {
      "cmd": "gcl::centerBox",
      "cmds": [
        "set_start_widget",
        "set_center_widget",
        "set_end_widget",
        "setStartWidget",
        "setCenterWidget",
        "setEndWidget",
        "get_start_widget",
        "getStartWidget",
        "get_center_widget",
        "getCenterWidget",
        "get_end_widget",
        "getEndWidget"
      ],
      "props": {
        "-baselinePosition": "str",
        "-position": "int"
      },
      "signals": []
    },
    "grid": {
      "cmd": "gcl::grid",
      "props": {
        "-rowSpacing": "int",
        "-columnSpacing": "int",
        "-homogeneous": "bool",
        "-rowHomogeneous": "str",
        "-columnHomogeneous": "str",
        "-spacing": "int",
        "-baselineRow": "str"
      },
      "cmds": [
        "attach"
      ],
      "signals": []
    },
    "stack": {
      "cmd": "gcl::stack",
      "props": {
        "-transitionType": "enum",
        "-visibleChild": "str",
        "-hhomogeneous": "str",
        "-vhomogeneous": "str",
        "-transitionDuration": "str",
        "-interpolateSize": "str"
      },
      "cmds": [
        "showChild",
        "setVisibleChild"
      ],
      "signals": []
    },
    "stackSwitcher": {
      "cmd": "gcl::stackSwitcher",
      "props": {
        "-stack": "wdg"
      },
      "signals": []
    },
    "revealer": {
      "cmd": "gcl::revealer",
      "props": {
        "-revealChild": "bool",
        "-transitionType": "enum",
        "-child": "wdg",
        "-transitionDuration": "str"
      },
      "signals": []
    },
    "expander": {
      "cmd": "gcl::expander",
      "props": {
        "-label": "str",
        "-expanded": "bool",
        "-useUnderline": "bool",
        "-useMarkup": "bool",
        "-resizeToplevel": "bool",
        "-onActivate": "script",
        "-child": "wdg"
      },
      "signals": [
        "activate"
      ]
    },
    "frame": {
      "cmd": "gcl::frame",
      "props": {
        "-label": "str",
        "-child": "wdg",
        "-labelWidget": "str"
      },
      "signals": []
    },
    "aspectFrame": {
      "cmd": "gcl::aspectFrame",
      "props": {
        "-ratio": "float",
        "-obeyChild": "bool",
        "-xalign": "float",
        "-yalign": "float",
        "-child": "wdg",
        "-label": "str"
      },
      "signals": []
    },
    "scrolledWindow": {
      "cmd": "gcl::scrolledWindow",
      "props": {
        "-hPolicy": "enum",
        "-vPolicy": "enum",
        "-hscrollbarPolicy": "enum",
        "-vscrollbarPolicy": "enum",
        "-scrollbar": "list",
        "-child": "wdg",
        "-hasFrame": "bool",
        "-minContentWidth": "str",
        "-minContentHeight": "str",
        "-maxContentWidth": "str",
        "-maxContentHeight": "str",
        "-propagateNaturalWidth": "str",
        "-propagateNaturalHeight": "str",
        "-hasArrow": "bool"
      },
      "cmds": [
        "getVScroll",
        "getHScroll",
        "setVScroll",
        "setHScroll",
        "scrollToBottom",
        "scrollToTop"
      ],
      "signals": []
    },
    "overlay": {
      "cmd": "gcl::overlay",
      "props": {
        "-child": "wdg"
      },
      "cmds": [
        "addOverlay"
      ],
      "signals": []
    },
    "popover": {
      "cmd": "gcl::popover",
      "props": {
        "-child": "wdg",
        "-autohide": "bool",
        "-hasArrow": "bool",
        "-relativeTo": "str",
        "-position": "int"
      },
      "cmds": [
        "popup",
        "popdown",
        "setOffset",
        "set_offset",
        "setPointingTo",
        "set_pointing_to"
      ],
      "signals": []
    },
    "headerBar": {
      "cmd": "gcl::headerBar",
      "props": {
        "-showTitleButtons": "bool",
        "-title": "str",
        "-buttons": "str",
        "-titleWidget": "str",
        "-child": "wdg"
      },
      "signals": []
    },
    "actionBar": {
      "cmd": "gcl::actionBar",
      "cmds": [
        "add",
        "addCenter",
        "addEnd"
      ],
      "props": {},
      "signals": []
    },
    "infoBar": {
      "cmd": "gcl::infoBar",
      "props": {
        "-messageType": "enum",
        "-showCloseButton": "bool",
        "-type": "str",
        "-child": "wdg"
      },
      "signals": []
    },
    "searchBar": {
      "cmd": "gcl::searchBar",
      "props": {
        "-searchModeEnabled": "bool",
        "-child": "wdg",
        "-mode": "enum",
        "-enabled": "int"
      },
      "signals": []
    },
    "notebook": {
      "cmd": "gcl::notebook",
      "props": {
        "-scrollable": "bool",
        "-showTabs": "bool",
        "-tabPos": "enum",
        "-showBorder": "bool",
        "-enablePopup": "bool",
        "-groupName": "str",
        "-detachable": "str"
      },
      "cmds": [
        "addPage",
        "removePage",
        "set_current_page",
        "get_current_page",
        "add",
        "setCurrentPage",
        "getCurrentPage",
        "get_n_pages",
        "getNPages",
        "clear",
        "set_action_widget",
        "setActionWidget",
        "get_nth_page",
        "getNthPage",
        "nthPage",
        "tab",
        "tabLabel",
        "getTabLabel"
      ],
      "subcmds": {
        "tab": [
          "detach"
        ]
      },
      "signals": []
    },
    "multiPaned": {
      "cmd": "gcl::multiPaned",
      "props": {
        "-orientation": "enum",
        "-children": "list",
        "-positions": "list",
        "-proportions": "list",
        "-shrinkChildren": "bool",
        "-resizeMode": "enum",
        "-wideHandle": "bool",
        "-hexpand": "bool",
        "-vexpand": "bool",
        "-onPositionChanged": "script"
      },
      "cmds": [
        "add",
        "insert",
        "remove",
        "clear",
        "children",
        "count",
        "paneds",
        "setPosition",
        "getPosition",
        "setPositions",
        "getPositions",
        "setShrinkChild",
        "getShrinkChild",
        "setResizeChild",
        "getResizeChild"
      ],
      "signals": [
        "notify::position"
      ]
    },
    "paned": {
      "cmd": "gcl::paned",
      "props": {
        "-orientation": "enum",
        "-position": "int",
        "-proportion": "str",
        "-wideHandle": "str",
        "-shrinkStartChild": "str",
        "-shrinkEndChild": "str"
      },
      "cmds": [
        "set_start_child",
        "set_end_child",
        "add",
        "setStartChild",
        "setEndChild",
        "get_start_child",
        "getStartChild",
        "get_end_child",
        "getEndChild",
        "set_resize_start_child",
        "setResizeStartChild",
        "set_resize_end_child",
        "setResizeEndChild",
        "set_shrink_start_child",
        "setShrinkStartChild",
        "set_shrink_end_child",
        "setShrinkEndChild",
        "get_shrink_start_child",
        "getShrinkStartChild",
        "get_shrink_end_child",
        "getShrinkEndChild"
      ],
      "signals": []
    },
    "comboBox": {
      "cmd": "gcl::comboBox",
      "props": {
        "-active": "int",
        "-variable": "var",
        "-onChanged": "script"
      },
      "cmds": [
        "append"
      ],
      "signals": [
        "changed"
      ]
    },
    "dropDown": {
      "cmd": "gcl::dropDown",
      "props": {
        "-model": "obj",
        "-selected": "int",
        "-enableSearch": "bool",
        "-onChanged": "script",
        "-variable": "var"
      },
      "cmds": [
        "configure",
        "cget",
        "get_selected_string",
        "getSelectedString",
        "get"
      ],
      "signals": [
        "notify::selected"
      ]
    },
    "spinButton": {
      "cmd": "gcl::spinButton",
      "props": {
        "-value": "double",
        "-onChanged": "script",
        "-climbRate": "str",
        "-snapToTicks": "str",
        "-numeric": "str",
        "-digits": "str",
        "-from": "double",
        "-to": "double",
        "-lower": "str",
        "-upper": "str",
        "-step": "str",
        "-variable": "var"
      },
      "signals": [
        "value-changed"
      ]
    },
    "scale": {
      "cmd": "gcl::scale",
      "props": {
        "-value": "double",
        "-from": "double",
        "-to": "double",
        "-orientation": "enum",
        "-onChanged": "script",
        "-drawValue": "bool",
        "-lower": "str",
        "-upper": "str",
        "-variable": "var",
        "-onValueChanged": "script",
        "-onSeek": "script",
        "-roundDigits": "str",
        "-digits": "str",
        "-hasOrigin": "bool",
        "-valuePos": "str",
        "-step": "str"
      },
      "cmds": [
        "get",
        "set",
        "addMark"
      ],
      "signals": [
        "value-changed",
        "change-value"
      ]
    },
    "progressBar": {
      "cmd": "gcl::progressBar",
      "props": {
        "-fraction": "double",
        "-text": "str",
        "-showText": "bool",
        "-orientation": "enum",
        "-inverted": "str",
        "-pulseStep": "str"
      },
      "cmds": [
        "pulse"
      ],
      "signals": []
    },
    "spinner": {
      "cmd": "gcl::spinner",
      "props": {
        "-active": "bool"
      },
      "cmds": [
        "start",
        "stop"
      ],
      "signals": []
    },
    "switch": {
      "cmd": "gcl::switch",
      "props": {
        "-active": "bool",
        "-onStateSet": "script"
      },
      "cmds": [
        "get",
        "set"
      ],
      "signals": [
        "state-set"
      ]
    },
    "image": {
      "cmd": "gcl::image",
      "props": {
        "-file": "str",
        "-iconName": "str",
        "-pixelSize": "int",
        "-pixbuf": "str",
        "-stock": "str",
        "-resource": "str",
        "-useFallback": "bool",
        "-alternativeText": "str"
      },
      "cmds": [
        "set"
      ],
      "signals": []
    },
    "picture": {
      "cmd": "gcl::picture",
      "props": {
        "-file": "str",
        "-keepAspectRatio": "bool",
        "-canShrink": "bool",
        "-contentFit": "enum",
        "-pixbuf": "str",
        "-paintable": "str"
      },
      "signals": []
    },
    "video": {
      "cmd": "gcl::video",
      "props": {
        "-file": "str",
        "-autoplay": "bool",
        "-loop": "bool",
        "-filename": "str",
        "-graphicsOffload": "str"
      },
      "cmds": [
        "play",
        "pause",
        "stop",
        "seek",
        "getDuration",
        "getPosition",
        "getPlaying"
      ],
      "signals": []
    },
    "audio": {
      "cmd": "gcl::audio",
      "props": {
        "-file": "str",
        "-autoplay": "bool",
        "-loop": "bool",
        "-filename": "str"
      },
      "cmds": [
        "play",
        "pause",
        "stop",
        "seek",
        "getDuration",
        "getPosition",
        "getPlaying"
      ],
      "signals": []
    },
    "webView": {
      "cmd": "gcl::webView",
      "props": {
        "-uri": "str",
        "-zoomLevel": "double",
        "-backgroundColor": "str",
        "-developerExtras": "bool",
        "-onConsoleMessage": "script",
        "-onLoadChanged": "script",
        "-onContextMenu": "script"
      },
      "signals": [
        "load-changed",
        "context-menu"
      ],
      "cmds": [
        "loadUri",
        "loadHtml",
        "reload",
        "stop",
        "goBack",
        "goForward",
        "addMessageHandler",
        "evaluate",
        "evaluateWithResult",
        "inspect",
        "showInspector",
        "closeInspector",
        "setBackgroundColor",
        "getBackgroundColor",
        "evaluate_with_result"
      ]
    },
    "calendar": {
      "cmd": "gcl::calendar",
      "props": {
        "-year": "int",
        "-month": "int",
        "-day": "int",
        "-showHeading": "bool",
        "-showDayNames": "bool",
        "-showWeekNumbers": "bool",
        "-onDaySelected": "script",
        "-onNextMonth": "script",
        "-onPrevMonth": "script",
        "-onNextYear": "script",
        "-onPrevYear": "script"
      },
      "signals": [
        "day-selected",
        "next-month",
        "prev-month",
        "next-year",
        "prev-year"
      ]
    },
    "separator": {
      "cmd": "gcl::separator",
      "props": {
        "-orientation": "enum"
      },
      "signals": []
    },
    "levelBar": {
      "cmd": "gcl::levelBar",
      "props": {
        "-value": "double",
        "-minValue": "double",
        "-maxValue": "double",
        "-mode": "enum"
      },
      "signals": []
    },
    "text": {
      "cmd": "gcl::text",
      "props": {
        "-text": "str",
        "-useMarkup": "bool",
        "-wrapMode": "enum",
        "-editable": "bool",
        "-leftMargin": "int",
        "-rightMargin": "int",
        "-pixelsAboveLines": "int",
        "-smartQuotes": "bool",
        "-smartQuoteStyle": "str",
        "-smartQuotesWrapSelection": "bool",
        "-cursorVisible": "str",
        "-justification": "str",
        "-topMargin": "str",
        "-bottomMargin": "str",
        "-indent": "str",
        "-pixelsBelowLines": "str",
        "-pixelsInsideWrap": "str",
        "-monospace": "str",
        "-acceptsTab": "str",
        "-overwrite": "str",
        "-inputPurpose": "str",
        "-inputHints": "str",
        "-onChanged": "script",
        "-onInsertAtCursor": "script",
        "-onDeleteFromCursor": "script",
        "-onMoveCursor": "script",
        "-onExtendSelection": "script",
        "-onInsertEmoji": "script",
        "-onMarkSet": "script",
        "-useMarkdown": "bool",
        "-dynamicMDTable": "str",
        "-buffer": "str",
        "-tabs": "str",
        "-extraMenu": "str",
        "-imModule": "str"
      },
      "cmds": [
        "get",
        "insert",
        "insertDot",
        "insertImage",
        "insertLatex",
        "load",
        "mark",
        "replace",
        "save",
        "search",
        "selection",
        "tag",
        "add",
        "clear",
        "copy",
        "cut",
        "dump",
        "getCursor",
        "getLength",
        "getLineCount",
        "getMarkup",
        "index",
        "insertMarkup",
        "lorem",
        "options",
        "paste",
        "redo",
        "scrollToMark",
        "select",
        "set",
        "setCursor",
        "spell",
        "type",
        "undo",
        "verse",
        "erase",
        "bufferToWindowCoords",
        "windowToBufferCoords",
        "addChild",
        "addOverlay",
        "moveOverlay",
        "addContextMenuItem"
      ],
      "subcmds": {
        "tag": [
          "create",
          "configure",
          "add",
          "remove",
          "delete",
          "names"
        ],
        "mark": [
          "create",
          "delete",
          "move",
          "getIndex",
          "cmds",
          "options spell:check",
          "init",
          "suggest",
          "lang",
          "underline tag:add",
          "apply",
          "clear",
          "cget",
          "configure",
          "get",
          "names",
          "pointer",
          "remove",
          "options"
        ],
        "selection": [
          "get",
          "delete",
          "range"
        ]
      },
      "signals": [
        "changed",
        "insert-at-cursor",
        "delete-from-cursor",
        "move-cursor",
        "extend-selection",
        "insert-emoji"
      ]
    },
    "sourceView": {
      "cmd": "gcl::sourceView",
      "props": {
        "-showLineNumbers": "bool",
        "-autoIndent": "bool",
        "-language": "str",
        "-scheme": "str",
        "-smartQuotes": "bool",
        "-smartQuoteStyle": "str",
        "-smartQuotesWrapSelection": "bool",
        "-editable": "bool",
        "-cursorVisible": "str",
        "-wrapMode": "enum",
        "-justification": "str",
        "-leftMargin": "int",
        "-rightMargin": "int",
        "-topMargin": "str",
        "-bottomMargin": "str",
        "-indent": "str",
        "-pixelsAboveLines": "int",
        "-pixelsBelowLines": "str",
        "-pixelsInsideWrap": "str",
        "-monospace": "str",
        "-acceptsTab": "str",
        "-overwrite": "str",
        "-inputPurpose": "str",
        "-inputHints": "str",
        "-onChanged": "script",
        "-onInsertAtCursor": "script",
        "-onDeleteFromCursor": "script",
        "-onMoveCursor": "script",
        "-onExtendSelection": "script",
        "-onInsertEmoji": "script",
        "-onMarkSet": "script",
        "-useMarkup": "bool",
        "-useMarkdown": "bool",
        "-dynamicMDTable": "str",
        "-text": "str",
        "-buffer": "str",
        "-tabs": "str",
        "-extraMenu": "str",
        "-imModule": "str",
        "-showLineMarks": "bool",
        "-highlightCurrentLine": "str",
        "-indentWidth": "str",
        "-tabWidth": "str",
        "-insertSpaces": "str",
        "-highlightBrackets": "str",
        "-showRightMargin": "bool",
        "-rightMarginPosition": "str",
        "-smartHomeEnd": "bool",
        "-spaceDraw": "str",
        "-autoClosePairs": "bool"
      },
      "cmds": [
        "loadLanguage",
        "loadScheme",
        "add",
        "clear",
        "copy",
        "cut",
        "dump",
        "get",
        "getCursor",
        "getLength",
        "getLineCount",
        "getMarkup",
        "index",
        "insert",
        "insertMarkup",
        "insertImage",
        "insertLatex",
        "insertDot",
        "load",
        "lorem",
        "mark",
        "options",
        "paste",
        "redo",
        "replace",
        "save",
        "scrollToMark",
        "search",
        "select",
        "selection",
        "set",
        "setCursor",
        "spell",
        "tag",
        "type",
        "undo",
        "verse",
        "erase",
        "bufferToWindowCoords",
        "windowToBufferCoords",
        "addChild",
        "addOverlay",
        "moveOverlay",
        "addContextMenuItem",
        "spaceDrawer",
        "gutter",
        "hover",
        "completion",
        "pushSnippet",
        "fold"
      ],
      "subcmds": {
        "search": [
          "settings",
          "context",
          "configure",
          "cget",
          "forward",
          "backward",
          "replace",
          "replace_all",
          "count",
          "position spell:check",
          "init",
          "suggest",
          "lang",
          "underline spaceDrawer:enable",
          "set gutter:get",
          "insert",
          "remove",
          "reorder hover:addProvider",
          "removeProvider completion:addProvider",
          "removeProvider",
          "show",
          "hide"
        ]
      },
      "signals": [
        "changed",
        "insert-at-cursor",
        "delete-from-cursor",
        "move-cursor",
        "extend-selection",
        "insert-emoji"
      ]
    },
    "glArea": {
      "cmd": "gcl::glArea",
      "props": {
        "-onRender": "script",
        "-onResize": "script",
        "-autoRender": "bool",
        "-onRealize": "script",
        "-onUnrealize": "script",
        "-hasDepthBuffer": "bool",
        "-hasStencilBuffer": "bool"
      },
      "cmds": [
        "queue_render",
        "make_current",
        "queueRender",
        "makeCurrent",
        "get_error",
        "getError",
        "set_error",
        "setError"
      ],
      "signals": [
        "render",
        "resize",
        "realize",
        "unrealize"
      ]
    },
    "columnView": {
      "cmd": "gcl::columnView",
      "props": {
        "-model": "obj",
        "-variable": "var",
        "-showColumnSeparators": "bool",
        "-showRowSeparators": "bool",
        "-reorderable": "str",
        "-enableRubberband": "bool",
        "-singleClickActivate": "str",
        "-onActivate": "script"
      },
      "cmds": [
        "addColumn",
        "setFactory",
        "scrollTo",
        "getSorter",
        "enableSorting"
      ],
      "signals": [
        "activate"
      ]
    },
    "shuttle": {
      "cmd": "gcl::shuttle",
      "props": {
        "-available": "list",
        "-accepted": "list"
      },
      "signals": []
    },
    "listView": {
      "cmd": "gcl::listView",
      "props": {
        "-model": "obj",
        "-singleClickActivate": "str",
        "-onActivate": "script"
      },
      "cmds": [
        "setFactory",
        "scrollTo"
      ],
      "signals": [
        "activate"
      ]
    },
    "gridView": {
      "cmd": "gcl::gridView",
      "props": {
        "-model": "obj",
        "-maxColumns": "int",
        "-minColumns": "str",
        "-enableRubberband": "bool"
      },
      "cmds": [
        "setFactory",
        "scrollTo"
      ],
      "signals": []
    },
    "emojiChooser": {
      "cmd": "gcl::emojiChooser",
      "signals": [
        "emoji-picked"
      ],
      "props": {
        "-onEmojiPicked": "script",
        "-picked": "str"
      },
      "cmds": [
        "popup",
        "popdown"
      ]
    },
    "aboutDialog": {
      "cmd": "gcl::aboutDialog",
      "props": {
        "-programName": "str",
        "-version": "str",
        "-copyright": "str",
        "-website": "str",
        "-title": "str",
        "-x": "str",
        "-y": "str",
        "-width": "int",
        "-height": "int",
        "-defaultWidth": "int",
        "-defaultHeight": "int",
        "-defaultSize": "str",
        "-resizable": "bool",
        "-modal": "bool",
        "-decorated": "bool",
        "-deletable": "bool",
        "-iconName": "str",
        "-maximized": "bool",
        "-fullscreen": "bool",
        "-transient": "wdg",
        "-destroyWithParent": "str",
        "-hideOnClose": "str",
        "-handleMenubarAccel": "str",
        "-focusVisible": "str",
        "-onDestroy": "script",
        "-onClose": "script",
        "-onRealize": "script",
        "-onMap": "script",
        "-onUnmap": "script",
        "-child": "wdg",
        "-geometry": "str",
        "-onDelete": "script",
        "-onShow": "script",
        "-hasToplevelFocus": "bool",
        "-screen": "str",
        "-setSize": "str",
        "-monitor": "str",
        "-headerBar": "wdg",
        "-titlebar": "str",
        "-useHeaderBar": "bool",
        "-websiteLabel": "str",
        "-comments": "str",
        "-license": "str",
        "-translatorCredits": "str",
        "-authors": "str",
        "-artists": "str",
        "-documenters": "str",
        "-logo": "str",
        "-systemInformation": "str",
        "-wrapLicense": "bool"
      },
      "cmds": [
        "close",
        "maximize",
        "unmaximize",
        "fullscreen",
        "unfullscreen",
        "minimize",
        "iconify",
        "present",
        "beep",
        "center",
        "centre",
        "defaultSize",
        "remove",
        "moveToMonitor",
        "setFocus",
        "set_transient_for"
      ],
      "signals": [
        "close-request",
        "realize",
        "map",
        "unmap"
      ]
    },
    "fileDialog": {
      "cmd": "gcl::fileDialog",
      "props": {
        "-title": "str",
        "-acceptLabel": "str",
        "-modal": "bool",
        "-fileFilters": "str",
        "-initialName": "str",
        "-initialFolder": "str",
        "-initialFile": "str",
        "-action": "str",
        "-parent": "wdg"
      },
      "cmds": [
        "open",
        "save",
        "selectFolder"
      ],
      "signals": []
    },
    "shortcutsWindow": {
      "cmd": "gcl::shortcutsWindow",
      "props": {
        "-sectionName": "str",
        "-title": "str",
        "-x": "str",
        "-y": "str",
        "-width": "int",
        "-height": "int",
        "-defaultWidth": "int",
        "-defaultHeight": "int",
        "-defaultSize": "str",
        "-resizable": "bool",
        "-modal": "bool",
        "-decorated": "bool",
        "-deletable": "bool",
        "-iconName": "str",
        "-maximized": "bool",
        "-fullscreen": "bool",
        "-transient": "wdg",
        "-destroyWithParent": "str",
        "-hideOnClose": "str",
        "-handleMenubarAccel": "str",
        "-focusVisible": "str",
        "-onDestroy": "script",
        "-onClose": "script",
        "-onRealize": "script",
        "-onMap": "script",
        "-onUnmap": "script",
        "-child": "wdg",
        "-geometry": "str",
        "-onDelete": "script",
        "-onShow": "script",
        "-hasToplevelFocus": "bool",
        "-screen": "str",
        "-setSize": "str",
        "-monitor": "str",
        "-headerBar": "wdg",
        "-titlebar": "str",
        "-useHeaderBar": "bool",
        "-viewName": "str"
      },
      "cmds": [
        "close",
        "maximize",
        "unmaximize",
        "fullscreen",
        "unfullscreen",
        "minimize",
        "iconify",
        "present",
        "beep",
        "center",
        "centre",
        "defaultSize",
        "remove",
        "moveToMonitor",
        "setFocus",
        "set_transient_for"
      ],
      "signals": [
        "close-request",
        "realize",
        "map",
        "unmap"
      ]
    },
    "listStore": {
      "cmd": "gcl::listStore",
      "cmds": [
        "append",
        "get",
        "clear",
        "count",
        "destroy"
      ],
      "props": {},
      "signals": []
    },
    "selectionModel": {
      "cmd": "gcl::selectionModel",
      "props": {
        "-onSelectionChanged": "script",
        "-changed": "str"
      },
      "cmds": [
        "getSelection",
        "getSelectedData",
        "setSelection",
        "destroy"
      ],
      "signals": [
        "selection-changed"
      ]
    },
    "treeListModel": {
      "cmd": "gcl::treeListModel",
      "props": {
        "-passthrough": "bool",
        "-autoexpand": "bool"
      },
      "cmds": [
        "destroy"
      ],
      "signals": []
    },
    "sortListModel": {
      "cmd": "gcl::sortListModel",
      "cmds": [
        "destroy"
      ],
      "props": {},
      "signals": []
    },
    "filterListModel": {
      "cmd": "gcl::filterListModel",
      "cmds": [
        "destroy"
      ],
      "props": {},
      "signals": []
    },
    "customFilter": {
      "cmd": "gcl::customFilter",
      "cmds": [
        "destroy"
      ],
      "props": {},
      "signals": []
    },
    "customSorter": {
      "cmd": "gcl::customSorter",
      "cmds": [
        "destroy"
      ],
      "props": {},
      "signals": []
    },
    "multiSorter": {
      "cmd": "gcl::multiSorter",
      "cmds": [
        "destroy"
      ],
      "props": {},
      "signals": []
    },
    "stringSorter": {
      "cmd": "gcl::stringSorter",
      "cmds": [
        "destroy"
      ],
      "props": {},
      "signals": []
    },
    "numericSorter": {
      "cmd": "gcl::numericSorter",
      "cmds": [
        "destroy"
      ],
      "props": {},
      "signals": []
    },
    "fixed": {
      "cmd": "gcl::fixed",
      "cmds": [
        "put",
        "move",
        "remove"
      ],
      "props": {},
      "signals": []
    },
    "stackSidebar": {
      "cmd": "gcl::stackSidebar",
      "props": {
        "-stack": "obj"
      },
      "signals": []
    },
    "scrollbar": {
      "cmd": "gcl::scrollbar",
      "props": {
        "-orientation": "enum",
        "-adjustment": "obj"
      },
      "signals": []
    },
    "viewport": {
      "cmd": "gcl::viewport",
      "props": {
        "-child": "wdg",
        "-hadjustment": "obj",
        "-vadjustment": "obj",
        "-scroll-to-focus": "bool"
      },
      "signals": []
    },
    "shortcutLabel": {
      "cmd": "gcl::shortcutLabel",
      "props": {
        "-accelerator": "str",
        "-disabledText": "str"
      },
      "signals": []
    },
    "windowControls": {
      "cmd": "gcl::windowControls",
      "props": {
        "-decoration": "str",
        "-empty": "bool"
      },
      "signals": []
    },
    "windowHandle": {
      "cmd": "gcl::windowHandle",
      "props": {
        "-child": "wdg"
      },
      "signals": []
    },
    "fontDialog": {
      "cmd": "gcl::fontDialog",
      "props": {
        "-title": "str",
        "-modal": "bool",
        "-language": "str",
        "-filter": "str"
      },
      "signals": []
    },
    "fontDialogButton": {
      "cmd": "gcl::fontDialogButton",
      "props": {
        "-dialog": "obj",
        "-fontDesc": "ptr",
        "-useFont": "bool",
        "-useSize": "bool",
        "-onChanged": "script",
        "-font": "str",
        "-features": "str",
        "-fontFeatures": "str",
        "-language": "str"
      },
      "signals": [
        "notify::font-desc"
      ],
      "cmds": [
        "get",
        "set"
      ]
    },
    "mediaControls": {
      "cmd": "gcl::mediaControls",
      "props": {
        "-mediaStream": "obj"
      },
      "signals": []
    },
    "lockButton": {
      "cmd": "gcl::lockButton",
      "props": {
        "-permission": "obj"
      },
      "signals": []
    },
    "graphicsOffload": {
      "cmd": "gcl::graphicsOffload",
      "props": {
        "-child": "wdg",
        "-enabled": "int"
      },
      "signals": []
    },
    "treeExpander": {
      "cmd": "gcl::treeExpander",
      "props": {
        "-child": "wdg",
        "-listRow": "obj"
      },
      "cmds": [
        "setRow"
      ],
      "signals": []
    },
    "actionButton": {
      "cmd": "gcl::actionButton",
      "props": {
        "-actionMap": "dict",
        "-selected": "str",
        "-buttonStyleClass": "str",
        "-dropdownStyleClass": "str",
        "-dropdownHasFrame": "bool",
        "-spacing": "int",
        "-popoverStyleClass": "str",
        "-flat": "bool",
        "-onAction": "script",
        "-cssClasses": "str"
      },
      "cmds": [
        "component",
        "configure",
        "cget",
        "execute"
      ],
      "signals": []
    },
    "card": {
      "cmd": "gcl::card",
      "props": {
        "-title": "str",
        "-subtitle": "str",
        "-child": "wdg",
        "-description": "str",
        "-iconName": "str",
        "-iconSize": "str",
        "-iconColor": "str",
        "-buttonLabel": "str",
        "-buttonStyle": "str",
        "-buttonBackground": "str",
        "-buttonColor": "str",
        "-cardBackground": "str",
        "-cardBorderColor": "str",
        "-titleColor": "str",
        "-descriptionColor": "str",
        "-onClicked": "script"
      },
      "cmds": [
        "invoke",
        "component"
      ],
      "signals": []
    },
    "preferencesDialog": {
      "cmd": "gcl::preferencesDialog",
      "props": {
        "-title": "str",
        "-parent": "wdg",
        "-transient": "wdg",
        "-prefs": "dict",
        "-defaultWidth": "int",
        "-defaultHeight": "int",
        "-onApply": "script",
        "-onCancel": "script",
        "-onHelp": "script",
        "-onClose": "script",
        "-onValidate": "script"
      },
      "cmds": [
        "addPage",
        "addCustomPage",
        "show",
        "present",
        "getPrefs",
        "getPref",
        "setPref",
        "getWidget",
        "getWindow",
        "syncWidgetsFromPrefs",
        "onApply",
        "onSaveAndClose",
        "onRestoreDefaults",
        "onCancel",
        "close"
      ],
      "signals": []
    },
    "assistant": {
      "cmd": "gcl::assistant",
      "props": {
        "-title": "str",
        "-modal": "bool",
        "-resizable": "bool",
        "-keepAbove": "bool",
        "-linear": "str",
        "-onPrepare": "script",
        "-onApply": "script",
        "-onCancel": "script",
        "-onClose": "script",
        "-onDelete": "script"
      },
      "cmds": [
        "configure",
        "cget",
        "show",
        "hide",
        "destroy",
        "addPage",
        "page"
      ],
      "subcmds": {
        "page": [
          "configure",
          "set"
        ]
      },
      "signals": []
    },
    "canvas": {
      "cmd": "gcl::canvas",
      "props": {
        "-width": "int",
        "-height": "int",
        "-request": "str",
        "-grid": "str",
        "-gridcolor": "str",
        "-snap": "str",
        "-background": "str",
        "-bg": "str"
      },
      "cmds": [
        "create",
        "find",
        "move",
        "itemconfigure",
        "itemcget",
        "bind",
        "delete",
        "addtag",
        "dtag",
        "gettags",
        "coords",
        "raise",
        "lower",
        "print",
        "gradient",
        "image",
        "pattern",
        "save",
        "dump",
        "load",
        "group"
      ],
      "subcmds": {
        "gradient": [
          "create image:create pattern:create"
        ]
      },
      "signals": []
    },
    "colorButton": {
      "cmd": "gcl::colorButton",
      "props": {
        "-title": "str",
        "-rgba": "str"
      },
      "signals": []
    },
    "colorDialog": {
      "cmd": "gcl::colorDialog",
      "props": {
        "-title": "str",
        "-withAlpha": "str",
        "-modal": "bool"
      },
      "signals": []
    },
    "colorDialogButton": {
      "cmd": "gcl::colorDialogButton",
      "props": {
        "-dialog": "obj",
        "-rgba": "str"
      },
      "signals": []
    },
    "columnViewColumn": {
      "cmd": "gcl::columnViewColumn",
      "props": {
        "-title": "str",
        "-fixedWidth": "str",
        "-resizable": "bool",
        "-expand": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "show",
        "hide",
        "destroy",
        "pointer",
        "type",
        "class",
        "parent",
        "add",
        "child",
        "clear",
        "commands",
        "options",
        "description",
        "signal_connect",
        "signalConnect",
        "getItem",
        "export",
        "add_css_class",
        "addCssClass",
        "remove_css_class",
        "removeCssClass",
        "tick",
        "width",
        "height",
        "focus",
        "has_focus",
        "grab_focus",
        "get_realized",
        "get_parent",
        "get_root",
        "get_native",
        "get_first_child",
        "addShortcut",
        "addScrollController"
      ],
      "signals": []
    },
    "dialog": {
      "cmd": "gcl::dialog",
      "props": {
        "-title": "str",
        "-text": "str",
        "-child": "wdg",
        "-buttons": "str",
        "-onResponse": "script",
        "-defaultResponse": "str",
        "-modal": "bool"
      },
      "signals": []
    },
    "dragSource": {
      "cmd": "gcl::dragSource",
      "props": {
        "-actions": "str",
        "-content": "str",
        "-onDragBegin": "script",
        "-onDragEnd": "script",
        "-onPrepare": "script"
      },
      "cmds": [
        "configure",
        "cget",
        "attach"
      ],
      "signals": [
        "drag-begin",
        "drag-end",
        "prepare"
      ]
    },
    "drawingArea": {
      "cmd": "gcl::drawingArea",
      "props": {
        "-onDraw": "script",
        "-actions": "str"
      },
      "signals": []
    },
    "dropTarget": {
      "cmd": "gcl::dropTarget",
      "props": {
        "-actions": "str",
        "-formats": "str",
        "-preload": "str",
        "-onDrop": "script",
        "-onAccept": "script",
        "-onEnter": "script",
        "-onLeave": "script"
      },
      "cmds": [
        "configure",
        "cget",
        "attach"
      ],
      "signals": [
        "drop",
        "accept",
        "enter",
        "motion",
        "leave"
      ]
    },
    "dropTargetAsync": {
      "cmd": "gcl::dropTargetAsync",
      "props": {
        "-actions": "str",
        "-formats": "str",
        "-onDrop": "script",
        "-onAccept": "script",
        "-onDragEnter": "script",
        "-onDragMotion": "script",
        "-onDragLeave": "script"
      },
      "cmds": [
        "configure",
        "cget",
        "attach"
      ],
      "signals": [
        "drop",
        "accept",
        "drag-enter",
        "drag-motion",
        "drag-leave"
      ]
    },
    "equalizer": {
      "cmd": "gcl::equalizer",
      "props": {
        "-bands": "str",
        "-onChanged": "script",
        "-preamp": "str",
        "-bypass": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "get",
        "set",
        "destroy",
        "pointer",
        "type",
        "class",
        "parent"
      ],
      "signals": []
    },
    "filmStrip": {
      "cmd": "gcl::filmStrip",
      "props": {
        "-file": "str",
        "-frames": "str",
        "-width": "int",
        "-height": "int",
        "-onSelect": "script"
      },
      "cmds": [
        "configure",
        "cget",
        "load",
        "clear",
        "destroy",
        "pointer",
        "type",
        "description"
      ],
      "signals": []
    },
    "flowBox": {
      "cmd": "gcl::flowBox",
      "props": {
        "-spacing": "int",
        "-columnSpacing": "int",
        "-rowSpacing": "int",
        "-homogeneous": "bool",
        "-minChildrenPerLine": "str",
        "-maxChildrenPerLine": "str",
        "-selectionMode": "str",
        "-activateOnSingleClick": "str",
        "-model": "obj",
        "-bind": "str"
      },
      "signals": []
    },
    "folderChooserButton": {
      "cmd": "gcl::folderChooserButton",
      "props": {
        "-title": "str",
        "-label": "str",
        "-onChanged": "script"
      },
      "signals": []
    },
    "fontButton": {
      "cmd": "gcl::fontButton",
      "props": {
        "-title": "str",
        "-font": "str",
        "-fontName": "str",
        "-language": "str",
        "-features": "str",
        "-fontFeatures": "str",
        "-previewText": "str",
        "-showPreviewEntry": "bool",
        "-useFont": "bool",
        "-useSize": "bool",
        "-modal": "bool",
        "-onFontSet": "script"
      },
      "cmds": [
        "get",
        "set"
      ],
      "signals": [
        "font-set"
      ]
    },
    "gutterRendererPixbuf": {
      "cmd": "gcl::gutterRendererPixbuf",
      "props": {
        "-iconName": "str",
        "-xpad": "str",
        "-ypad": "str",
        "-xalign": "float",
        "-yalign": "float",
        "-alignmentMode": "str",
        "-onQueryData": "script"
      },
      "cmds": [
        "configure",
        "cget",
        "pointer",
        "type"
      ],
      "signals": []
    },
    "gutterRendererText": {
      "cmd": "gcl::gutterRendererText",
      "props": {
        "-text": "str",
        "-markup": "str",
        "-xpad": "str",
        "-ypad": "str",
        "-xalign": "float",
        "-yalign": "float",
        "-alignmentMode": "str",
        "-onQueryData": "script"
      },
      "cmds": [
        "configure",
        "cget",
        "pointer",
        "type"
      ],
      "signals": []
    },
    "listBox": {
      "cmd": "gcl::listBox",
      "props": {
        "-selectionMode": "str",
        "-activateOnSingleClick": "str",
        "-showSeparators": "bool",
        "-onRowActivated": "script"
      },
      "signals": [
        "row-activated"
      ]
    },
    "listItem": {
      "cmd": "gcl::listItem",
      "props": {
        "-child": "wdg",
        "-selectable": "bool",
        "-activatable": "str"
      },
      "cmds": [
        "add"
      ],
      "signals": []
    },
    "managedTree": {
      "cmd": "gcl::managedTree",
      "props": {
        "-onChanged": "script",
        "-onSelected": "script",
        "-autoexpand": "bool"
      },
      "cmds": [
        "add",
        "remove",
        "set",
        "get",
        "load",
        "move",
        "prompt",
        "columns",
        "dndRow",
        "model",
        "attach",
        "destroy"
      ],
      "signals": []
    },
    "menu": {
      "cmd": "gcl::menu",
      "props": {
        "-label": "str"
      },
      "cmds": [
        "add"
      ],
      "signals": []
    },
    "menuBar": {
      "cmd": "gcl::menuBar",
      "props": {
        "-model": "obj"
      },
      "cmds": [
        "configure",
        "cget"
      ],
      "signals": []
    },
    "menuItem": {
      "cmd": "gcl::menuItem",
      "props": {
        "-label": "str",
        "-action": "str",
        "-accel": "str",
        "-onRightClick": "script"
      },
      "cmds": [
        "configure",
        "cget"
      ],
      "signals": []
    },
    "pixbuf": {
      "cmd": "gcl::pixbuf",
      "props": {
        "-file": "str",
        "-width": "int",
        "-height": "int",
        "-aspectRatio": "str",
        "-hasAlpha": "bool"
      },
      "cmds": [
        "pointer",
        "class",
        "geometry",
        "info",
        "copy",
        "scale",
        "resize",
        "save",
        "setPixel",
        "drawHistogram",
        "draw",
        "actions",
        "filter",
        "saturation",
        "gradient",
        "deskewAngle",
        "line",
        "rectangle",
        "text",
        "free",
        "delete",
        "destroy"
      ],
      "signals": []
    },
    "printOperation": {
      "cmd": "gcl::printOperation",
      "props": {
        "-nPages": "str",
        "-pages": "str",
        "-jobName": "str",
        "-onBeginPrint": "script",
        "-onDrawPage": "script",
        "-onEndPrint": "script"
      },
      "cmds": [
        "run",
        "configure",
        "cget",
        "pointer",
        "destroy"
      ],
      "signals": [
        "begin-print",
        "draw-page",
        "end-print"
      ]
    },
    "shortcutsGroup": {
      "cmd": "gcl::shortcutsGroup",
      "props": {
        "-title": "str",
        "-viewName": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "show",
        "hide",
        "destroy",
        "pointer",
        "type",
        "class",
        "parent",
        "add",
        "child",
        "clear",
        "commands",
        "options",
        "description",
        "signal_connect",
        "signalConnect",
        "getItem",
        "export",
        "add_css_class",
        "addCssClass",
        "remove_css_class",
        "removeCssClass",
        "tick",
        "width",
        "height",
        "focus",
        "has_focus",
        "grab_focus",
        "get_realized",
        "get_parent",
        "get_root",
        "get_native",
        "get_first_child",
        "addShortcut",
        "addScrollController"
      ],
      "signals": []
    },
    "shortcutsSection": {
      "cmd": "gcl::shortcutsSection",
      "props": {
        "-title": "str",
        "-maxHeight": "str",
        "-sectionName": "str",
        "-viewName": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "show",
        "hide",
        "destroy",
        "pointer",
        "type",
        "class",
        "parent",
        "add",
        "child",
        "clear",
        "commands",
        "options",
        "description",
        "signal_connect",
        "signalConnect",
        "getItem",
        "export",
        "add_css_class",
        "addCssClass",
        "remove_css_class",
        "removeCssClass",
        "tick",
        "width",
        "height",
        "focus",
        "has_focus",
        "grab_focus",
        "get_realized",
        "get_parent",
        "get_root",
        "get_native",
        "get_first_child",
        "addShortcut",
        "addScrollController"
      ],
      "signals": []
    },
    "shortcutsShortcut": {
      "cmd": "gcl::shortcutsShortcut",
      "props": {
        "-accelerator": "str",
        "-title": "str",
        "-actionName": "str",
        "-shortcutType": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "show",
        "hide",
        "destroy",
        "pointer",
        "type",
        "class",
        "parent",
        "add",
        "child",
        "clear",
        "commands",
        "options",
        "description",
        "signal_connect",
        "signalConnect",
        "getItem",
        "export",
        "add_css_class",
        "addCssClass",
        "remove_css_class",
        "removeCssClass",
        "tick",
        "width",
        "height",
        "focus",
        "has_focus",
        "grab_focus",
        "get_realized",
        "get_parent",
        "get_root",
        "get_native",
        "get_first_child",
        "addShortcut",
        "addScrollController"
      ],
      "signals": []
    },
    "sourceFile": {
      "cmd": "gcl::sourceFile",
      "props": {
        "-path": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "pointer",
        "type",
        "encoding",
        "newline"
      ],
      "signals": []
    },
    "sourceFileLoader": {
      "cmd": "gcl::sourceFileLoader",
      "props": {
        "-buffer": "str",
        "-file": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "pointer",
        "type",
        "load"
      ],
      "signals": []
    },
    "sourceFileSaver": {
      "cmd": "gcl::sourceFileSaver",
      "props": {
        "-buffer": "str",
        "-file": "str",
        "-encoding": "str",
        "-newlineType": "str",
        "-flags": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "pointer",
        "type",
        "save"
      ],
      "signals": []
    },
    "sourceMap": {
      "cmd": "gcl::sourceMap",
      "props": {
        "-editable": "bool",
        "-cursorVisible": "str",
        "-wrapMode": "enum",
        "-justification": "str",
        "-leftMargin": "int",
        "-rightMargin": "int",
        "-topMargin": "str",
        "-bottomMargin": "str",
        "-indent": "str",
        "-pixelsAboveLines": "int",
        "-pixelsBelowLines": "str",
        "-pixelsInsideWrap": "str",
        "-monospace": "str",
        "-acceptsTab": "str",
        "-overwrite": "str",
        "-inputPurpose": "str",
        "-inputHints": "str",
        "-onChanged": "script",
        "-onInsertAtCursor": "script",
        "-onDeleteFromCursor": "script",
        "-onMoveCursor": "script",
        "-onExtendSelection": "script",
        "-onInsertEmoji": "script",
        "-onMarkSet": "script",
        "-useMarkup": "bool",
        "-useMarkdown": "bool",
        "-dynamicMDTable": "str",
        "-text": "str",
        "-buffer": "str",
        "-tabs": "str",
        "-extraMenu": "str",
        "-imModule": "str",
        "-smartQuotes": "bool",
        "-smartQuoteStyle": "bool",
        "-smartQuotesWrapSelection": "bool",
        "-showLineNumbers": "bool",
        "-showLineMarks": "bool",
        "-highlightCurrentLine": "str",
        "-autoIndent": "bool",
        "-indentWidth": "str",
        "-tabWidth": "str",
        "-insertSpaces": "str",
        "-highlightBrackets": "str",
        "-showRightMargin": "bool",
        "-rightMarginPosition": "str",
        "-smartHomeEnd": "bool",
        "-scheme": "str",
        "-language": "str",
        "-spaceDraw": "str",
        "-autoClosePairs": "bool",
        "-view": "str"
      },
      "cmds": [
        "add",
        "clear",
        "copy",
        "cut",
        "dump",
        "get",
        "getCursor",
        "getLength",
        "getLineCount",
        "getMarkup",
        "index",
        "insert",
        "insertMarkup",
        "insertImage",
        "insertLatex",
        "insertDot",
        "load",
        "lorem",
        "mark",
        "options",
        "paste",
        "redo",
        "replace",
        "save",
        "scrollToMark",
        "search",
        "select",
        "selection",
        "set",
        "setCursor",
        "spell",
        "tag",
        "type",
        "undo",
        "verse",
        "erase",
        "bufferToWindowCoords",
        "windowToBufferCoords",
        "addChild",
        "addOverlay",
        "moveOverlay",
        "addContextMenuItem",
        "loadLanguage",
        "loadScheme",
        "spaceDrawer",
        "gutter",
        "hover",
        "completion",
        "pushSnippet",
        "fold"
      ],
      "subcmds": {
        "search": [
          "settings",
          "context",
          "configure",
          "cget",
          "forward",
          "backward",
          "replace",
          "replace_all",
          "count",
          "position spell:check",
          "init",
          "suggest",
          "lang",
          "underline spaceDrawer:enable",
          "set gutter:get",
          "insert",
          "remove",
          "reorder hover:addProvider",
          "removeProvider completion:addProvider",
          "removeProvider",
          "show",
          "hide"
        ]
      },
      "signals": [
        "changed",
        "insert-at-cursor",
        "delete-from-cursor",
        "move-cursor",
        "extend-selection",
        "insert-emoji"
      ]
    },
    "sourceSearchContext": {
      "cmd": "gcl::sourceSearchContext",
      "props": {
        "-buffer": "str",
        "-settings": "str",
        "-highlight": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "pointer",
        "type",
        "forward",
        "backward",
        "replace",
        "replace_all",
        "replaceAll",
        "getOccurrencesCount",
        "getOccurrencePosition"
      ],
      "signals": []
    },
    "sourceSearchSettings": {
      "cmd": "gcl::sourceSearchSettings",
      "props": {
        "-searchText": "str",
        "-caseSensitive": "str",
        "-atWordBoundaries": "str",
        "-wrapAround": "bool",
        "-regexEnabled": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "pointer",
        "type"
      ],
      "signals": []
    },
    "sourceSnippet": {
      "cmd": "gcl::sourceSnippet",
      "props": {
        "-trigger": "str",
        "-languageId": "str",
        "-description": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "pointer",
        "type"
      ],
      "signals": []
    },
    "table": {
      "cmd": "gcl::table",
      "props": {
        "-border": "str",
        "-cellpadding": "str",
        "-onCellSelected": "script"
      },
      "cmds": [
        "addRow",
        "getHandle",
        "pointer",
        "bindCellEdited",
        "set",
        "set_text",
        "set_raw_text",
        "setMarkup",
        "setImage",
        "removeRow",
        "clear",
        "setHeaderRows"
      ],
      "signals": []
    },
    "terminal": {
      "cmd": "gcl::terminal",
      "props": {
        "-cursorBlink": "str",
        "-cursorShape": "str",
        "-scrollback": "str",
        "-font": "str",
        "-inputEnabled": "str",
        "-onChildExited": "script",
        "-onWindowTitleChanged": "script",
        "-onBell": "script"
      },
      "cmds": [
        "spawn",
        "feed",
        "copy",
        "paste",
        "selectAll"
      ],
      "signals": [
        "child-exited",
        "window-title-changed",
        "bell"
      ]
    },
    "textMark": {
      "cmd": "gcl::textMark",
      "props": {
        "-leftGravity": "str"
      },
      "signals": []
    },
    "textTag": {
      "cmd": "gcl::textTag",
      "props": {
        "-background": "str",
        "-foreground": "str",
        "-font": "str",
        "-weight": "str",
        "-underline": "str",
        "-strikethrough": "str",
        "-scale": "str",
        "-editable": "bool",
        "-invisible": "str",
        "-justification": "str",
        "-leftMargin": "int",
        "-rightMargin": "int",
        "-indent": "str",
        "-rise": "str",
        "-underlineColor": "str",
        "-strikethroughColor": "str",
        "-pixelsAboveLines": "int",
        "-pixelsBelowLines": "str",
        "-pixelsInsideWrap": "str",
        "-wrapMode": "enum",
        "-paragraphBackground": "str",
        "-letterSpacing": "str",
        "-fontFeatures": "str",
        "-overline": "str",
        "-overlineColor": "str",
        "-backgroundFullHeight": "str",
        "-tabs": "str"
      },
      "signals": []
    },
    "timer": {
      "cmd": "gcl::timer",
      "cmds": [
        "start",
        "stop",
        "continue",
        "elapsed",
        "destroy",
        "class",
        "pointer"
      ],
      "props": {},
      "signals": []
    },
    "tree": {
      "cmd": "gcl::tree",
      "props": {
        "-onChanged": "script",
        "-onSelected": "script",
        "-autoexpand": "bool"
      },
      "cmds": [
        "add",
        "remove",
        "set",
        "get",
        "load",
        "move",
        "prompt",
        "columns",
        "dndRow",
        "model",
        "attach",
        "destroy"
      ],
      "signals": []
    },
    "waveform": {
      "cmd": "gcl::waveform",
      "props": {
        "-file": "str",
        "-position": "int",
        "-waveColor": "str",
        "-progressColor": "str",
        "-playheadColor": "str",
        "-barWidth": "str",
        "-barSpacing": "str",
        "-onSeek": "script",
        "-zoom": "str",
        "-scroll": "str"
      },
      "cmds": [
        "configure",
        "cget",
        "load",
        "clear",
        "destroy",
        "pointer",
        "type",
        "description"
      ],
      "signals": []
    },
    "webcam": {
      "cmd": "gcl::webcam",
      "props": {
        "-device": "str",
        "-resolution": "str",
        "-fps": "str",
        "-controls": "str",
        "-onChanged": "script"
      },
      "cmds": [
        "configure",
        "cget",
        "play",
        "pause",
        "stop",
        "snapshot",
        "record",
        "deviceList",
        "destroy",
        "pointer",
        "type",
        "class",
        "parent"
      ],
      "signals": []
    },
    "pdfView": {
      "cmd": "gcl::pdfView",
      "props": {
        "-file": "str",
        "-document": "obj",
        "-password": "str",
        "-page": "int",
        "-zoom": "float",
        "-rotation": "int",
        "-fitMode": "enum",
        "-continuous": "bool",
        "-nightMode": "bool",
        "-highlightColor": "str",
        "-showLinks": "bool",
        "-showAnnotations": "bool",
        "-annotationMode": "enum",
        "-annotationColor": "str",
        "-selectable": "bool",
        "-onPageChanged": "script",
        "-onZoomChanged": "script",
        "-onDocumentLoaded": "script",
        "-onLoadError": "script",
        "-onLinkClicked": "script",
        "-onTextSelected": "script",
        "-onAnnotationAdded": "script",
        "-onAnnotationUpdated": "script",
        "-onAnnotationRemoved": "script",
        "-onAnnotationSelected": "script"
      },
      "signals": [
        "page-changed",
        "zoom-changed",
        "document-loaded",
        "load-error",
        "link-clicked",
        "text-selected",
        "annotation-added",
        "annotation-updated",
        "annotation-removed",
        "annotation-selected"
      ],
      "cmds": [
        "load",
        "close",
        "save",
        "nextPage",
        "prevPage",
        "firstPage",
        "lastPage",
        "goToPage",
        "goToLabel",
        "getPageLabel",
        "getPageLabels",
        "setPageLabels",
        "zoomIn",
        "zoomOut",
        "fitWidth",
        "fitPage",
        "rotate",
        "nightMode",
        "search",
        "nextMatch",
        "prevMatch",
        "clearSearch",
        "getAnnotations",
        "addAnnotation",
        "updateAnnotation",
        "removeAnnotation",
        "getDocument",
        "getPageCount",
        "getCurrentPage",
        "configure",
        "cget"
      ]
    },
    "docView": {
      "cmd": "gcl::docView",
      "props": {
        "-file": "str",
        "-password": "str",
        "-zoom": "float",
        "-nightMode": "bool",
        "-onPageChanged": "script",
        "-onZoomChanged": "script",
        "-onDocumentLoaded": "script"
      },
      "signals": [
        "page-changed",
        "zoom-changed",
        "document-loaded"
      ],
      "cmds": [
        "load",
        "close",
        "page",
        "pageCount",
        "pageLabel",
        "pageLabels",
        "zoom",
        "nightMode",
        "search",
        "nextMatch",
        "prevMatch",
        "clearSearch",
        "outline",
        "metadata",
        "configure",
        "cget"
      ]
    }
  },
  "COMMON_PROPS": [
    "-visible",
    "-sensitive",
    "-opacity",
    "-halign",
    "-valign",
    "-hexpand",
    "-vexpand",
    "-margin",
    "-style",
    "-styleClass",
    "-tooltip",
    "-data",
    "-name",
    "-widthRequest",
    "-heightRequest",
    "-onMotion",
    "-onRightClick",
    "-onButtonPress",
    "-onButtonRelease",
    "-canFocus",
    "-focusable",
    "-focusOnClick",
    "-receivesDefault",
    "-canTarget",
    "-expand",
    "-marginTop",
    "-marginBottom",
    "-marginStart",
    "-marginEnd",
    "-cssClasses",
    "-widthGroup",
    "-heightGroup",
    "-width",
    "-height",
    "-defaultWidth",
    "-defaultHeight"
  ],
  "CORE_CMDS": [
    "gcl::init",
    "gcl::mainLoop",
    "gcl::update",
    "gcl::builder",
    "gcl::listStore",
    "gcl::selectionModel",
    "gcl::treeListModel",
    "gcl::css",
    "gcl::register_uri_scheme",
    "gcl::portalScreenshot",
    "gcl::pickColor",
    "gcl::screenCast"
  ],
  "ENUMS": {
    "orientation": {
      "horizontal": 0,
      "vertical": 1
    },
    "align": {
      "fill": 0,
      "start": 1,
      "end": 2,
      "center": 3
    },
    "policy": {
      "always": 0,
      "automatic": 1,
      "never": 2
    },
    "wrap_mode": {
      "none": 0,
      "char": 1,
      "word": 2,
      "word_char": 3
    },
    "justification": {
      "left": 0,
      "right": 1,
      "center": 2,
      "fill": 3
    },
    "transition": {
      "none": 0,
      "crossfade": 1,
      "slide-right": 2,
      "slide-left": 3,
      "slide-up": 4,
      "slide-down": 5
    },
    "pdf_fit_mode": {
      "none": 0,
      "width": 1,
      "page": 2
    },
    "pdf_rotation": {
      "0": 0,
      "90": 1,
      "180": 2,
      "270": 3
    },
    "pdf_annotation_mode": {
      "none": 0,
      "select": 1,
      "note": 2,
      "highlight": 3,
      "underline": 4,
      "strikeout": 5,
      "freetext": 6
    }
  }
}
