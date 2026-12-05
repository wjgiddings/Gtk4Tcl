{
  "metadata": {
    "version": "1.2.5",
    "REF": "Gtk4Tcl_Full_Spec_v1.2.5"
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
        "-child": "wdg"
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
        "moveToMonitor"
      ]
    },
    "button": {
      "cmd": "gcl::button",
      "props": {
        "-text": "str",
        "-iconName": "str",
        "-useUnderline": "bool",
        "-onClicked": "script"
      },
      "signals": [
        "clicked"
      ]
    },
    "checkButton": {
      "cmd": "gcl::checkButton",
      "props": {
        "-text": "str",
        "-active": "bool",
        "-variable": "var",
        "-onToggled": "script"
      },
      "signals": [
        "toggled"
      ]
    },
    "toggleButton": {
      "cmd": "gcl::toggleButton",
      "props": {
        "-text": "str",
        "-active": "bool",
        "-variable": "var",
        "-onToggled": "script"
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
        "-direction": "enum"
      }
    },
    "linkButton": {
      "cmd": "gcl::linkButton",
      "props": {
        "-uri": "str"
      }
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
        "-angle": "float"
      }
    },
    "entry": {
      "cmd": "gcl::entry",
      "props": {
        "-text": "str",
        "-variable": "var",
        "-placeholder": "str",
        "-editable": "bool",
        "-visibility": "bool",
        "-onActivate": "script"
      },
      "signals": [
        "activate",
        "changed"
      ],
      "cmds": [
        "insert",
        "clear",
        "get"
      ]
    },
    "searchEntry": {
      "cmd": "gcl::searchEntry",
      "props": {
        "-placeholder": "str",
        "-onChanged": "script",
        "-onActivate": "script"
      }
    },
    "passwordEntry": {
      "cmd": "gcl::passwordEntry",
      "props": {
        "-showPeekIcon": "bool"
      }
    },
    "editableLabel": {
      "cmd": "gcl::editableLabel",
      "props": {
        "-text": "str",
        "-editing": "bool"
      }
    },
    "box": {
      "cmd": "gcl::box",
      "props": {
        "-orientation": "enum",
        "-spacing": "int",
        "-homogeneous": "bool"
      }
    },
    "centerBox": {
      "cmd": "gcl::centerBox",
      "cmds": [
        "set_start_widget",
        "set_center_widget",
        "set_end_widget"
      ]
    },
    "grid": {
      "cmd": "gcl::grid",
      "props": {
        "-rowSpacing": "int",
        "-columnSpacing": "int",
        "-homogeneous": "bool"
      },
      "cmds": [
        "attach"
      ]
    },
    "stack": {
      "cmd": "gcl::stack",
      "props": {
        "-transitionType": "enum",
        "-visibleChild": "str"
      }
    },
    "stackSwitcher": {
      "cmd": "gcl::stackSwitcher",
      "props": {
        "-stack": "wdg"
      }
    },
    "revealer": {
      "cmd": "gcl::revealer",
      "props": {
        "-revealChild": "bool",
        "-transitionType": "enum",
        "-child": "wdg"
      }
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
        "-child": "wdg"
      }
    },
    "aspectFrame": {
      "cmd": "gcl::aspectFrame",
      "props": {
        "-ratio": "float",
        "-obeyChild": "bool"
      }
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
        "-hasFrame": "bool"
      }
    },
    "overlay": {
      "cmd": "gcl::overlay",
      "props": {
        "-child": "wdg"
      },
      "cmds": [
        "addOverlay"
      ]
    },
    "popover": {
      "cmd": "gcl::popover",
      "props": {
        "-child": "wdg",
        "-autohide": "bool",
        "-hasArrow": "bool"
      },
      "cmds": [
        "popup",
        "popdown"
      ]
    },
    "headerBar": {
      "cmd": "gcl::headerBar",
      "props": {
        "-showTitleButtons": "bool",
        "-title": "str"
      }
    },
    "actionBar": {
      "cmd": "gcl::actionBar",
      "cmds": [
        "add",
        "addCenter",
        "addEnd"
      ]
    },
    "infoBar": {
      "cmd": "gcl::infoBar",
      "props": {
        "-messageType": "enum",
        "-showCloseButton": "bool"
      }
    },
    "searchBar": {
      "cmd": "gcl::searchBar",
      "props": {
        "-searchModeEnabled": "bool",
        "-child": "wdg"
      }
    },
    "notebook": {
      "cmd": "gcl::notebook",
      "props": {
        "-scrollable": "bool",
        "-showTabs": "bool",
        "-tabPos": "enum"
      },
      "cmds": [
        "addPage",
        "removePage",
        "set_current_page",
        "get_current_page"
      ]
    },
    "paned": {
      "cmd": "gcl::paned",
      "props": {
        "-orientation": "enum",
        "-position": "int"
      },
      "cmds": [
        "set_start_child",
        "set_end_child"
      ]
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
      ]
    },
    "dropDown": {
      "cmd": "gcl::dropDown",
      "props": {
        "-model": "obj",
        "-selected": "int",
        "-enableSearch": "bool"
      }
    },
    "spinButton": {
      "cmd": "gcl::spinButton",
      "props": {
        "-value": "double",
        "-onChanged": "script"
      }
    },
    "scale": {
      "cmd": "gcl::scale",
      "props": {
        "-value": "double",
        "-from": "double",
        "-to": "double",
        "-orientation": "enum",
        "-onChanged": "script",
        "-drawValue": "bool"
      }
    },
    "progressBar": {
      "cmd": "gcl::progressBar",
      "props": {
        "-fraction": "double",
        "-text": "str",
        "-showText": "bool"
      },
      "cmds": [
        "pulse"
      ]
    },
    "spinner": {
      "cmd": "gcl::spinner",
      "props": {
        "-active": "bool"
      },
      "cmds": [
        "start",
        "stop"
      ]
    },
    "switch": {
      "cmd": "gcl::switch",
      "props": {
        "-active": "bool",
        "-onStateSet": "script"
      }
    },
    "image": {
      "cmd": "gcl::image",
      "props": {
        "-file": "str",
        "-iconName": "str",
        "-pixelSize": "int"
      },
      "cmds": [
        "set"
      ]
    },
    "picture": {
      "cmd": "gcl::picture",
      "props": {
        "-file": "str",
        "-keepAspectRatio": "bool",
        "-canShrink": "bool",
        "-contentFit": "enum"
      }
    },
    "video": {
      "cmd": "gcl::video",
      "props": {
        "-file": "str",
        "-autoplay": "bool",
        "-loop": "bool"
      },
      "cmds": [
        "play",
        "pause",
        "stop",
        "seek"
      ]
    },
    "audio": {
      "cmd": "gcl::audio",
      "props": {
        "-file": "str",
        "-autoplay": "bool",
        "-loop": "bool"
      },
      "cmds": [
        "play",
        "pause",
        "stop",
        "seek"
      ]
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
        "getBackgroundColor"
      ]
    },
    "calendar": {
      "cmd": "gcl::calendar",
      "props": {
        "-year": "int",
        "-month": "int",
        "-day": "int"
      }
    },
    "separator": {
      "cmd": "gcl::separator",
      "props": {
        "-orientation": "enum"
      }
    },
    "levelBar": {
      "cmd": "gcl::levelBar",
      "props": {
        "-value": "double",
        "-minValue": "double",
        "-maxValue": "double",
        "-mode": "enum"
      }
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
        "-smartQuotesWrapSelection": "bool"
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
        "tag"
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
          "getIndex"
        ],
        "selection": [
          "get",
          "delete",
          "range"
        ]
      }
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
        "-smartQuotesWrapSelection": "bool"
      },
      "cmds": [
        "loadLanguage",
        "loadScheme"
      ]
    },
    "glArea": {
      "cmd": "gcl::glArea",
      "props": {
        "-onRender": "script",
        "-onResize": "script",
        "-autoRender": "bool"
      },
      "cmds": [
        "queue_render",
        "make_current"
      ]
    },
    "columnView": {
      "cmd": "gcl::columnView",
      "props": {
        "-model": "obj"
      },
      "cmds": [
        "addColumn",
        "setFactory"
      ]
    },
    "shuttle": {
      "cmd": "gcl::shuttle",
      "props": {
        "-available": "list",
        "-accepted": "list"
      }
    },
    "listView": {
      "cmd": "gcl::listView",
      "props": {
        "-model": "obj"
      },
      "cmds": [
        "setFactory"
      ]
    },
    "gridView": {
      "cmd": "gcl::gridView",
      "props": {
        "-model": "obj",
        "-maxColumns": "int"
      },
      "cmds": [
        "setFactory"
      ]
    },
    "emojiChooser": {
      "cmd": "gcl::emojiChooser",
      "signals": [
        "emoji-picked"
      ]
    },
    "aboutDialog": {
      "cmd": "gcl::aboutDialog",
      "props": {
        "-programName": "str",
        "-version": "str",
        "-copyright": "str",
        "-website": "str"
      }
    },
    "fileDialog": {
      "cmd": "gcl::fileDialog",
      "props": {
        "-title": "str",
        "-acceptLabel": "str",
        "-modal": "bool"
      },
      "cmds": [
        "open",
        "save"
      ]
    },
    "shortcutsWindow": {
      "cmd": "gcl::shortcutsWindow",
      "props": {
        "-sectionName": "str"
      }
    },
    "listStore": {
      "cmd": "gcl::listStore",
      "cmds": [
        "append",
        "get",
        "clear",
        "count",
        "destroy"
      ]
    },
    "selectionModel": {
      "cmd": "gcl::selectionModel",
      "props": {
        "-onSelectionChanged": "script"
      },
      "cmds": [
        "getSelection",
        "getSelectedData",
        "setSelection",
        "destroy"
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
      ]
    },
    "sortListModel": {
      "cmd": "gcl::sortListModel",
      "cmds": [
        "destroy"
      ]
    },
    "filterListModel": {
      "cmd": "gcl::filterListModel",
      "cmds": [
        "destroy"
      ]
    },
    "customFilter": {
      "cmd": "gcl::customFilter",
      "cmds": [
        "destroy"
      ]
    },
    "customSorter": {
      "cmd": "gcl::customSorter",
      "cmds": [
        "destroy"
      ]
    },
    "multiSorter": {
      "cmd": "gcl::multiSorter",
      "cmds": [
        "destroy"
      ]
    },
    "stringSorter": {
      "cmd": "gcl::stringSorter",
      "cmds": [
        "destroy"
      ]
    },
    "numericSorter": {
      "cmd": "gcl::numericSorter",
      "cmds": [
        "destroy"
      ]
    },
    "fixed": {
      "cmd": "gcl::fixed",
      "cmds": [
        "put",
        "move",
        "remove"
      ]
    },
    "stackSidebar": {
      "cmd": "gcl::stackSidebar",
      "props": {
        "-stack": "obj"
      }
    },
    "scrollbar": {
      "cmd": "gcl::scrollbar",
      "props": {
        "-orientation": "enum",
        "-adjustment": "obj"
      }
    },
    "viewport": {
      "cmd": "gcl::viewport",
      "props": {
        "-child": "wdg",
        "-hadjustment": "obj",
        "-vadjustment": "obj",
        "-scroll-to-focus": "bool"
      }
    },
    "shortcutLabel": {
      "cmd": "gcl::shortcutLabel",
      "props": {
        "-accelerator": "str",
        "-disabledText": "str"
      }
    },
    "windowControls": {
      "cmd": "gcl::windowControls",
      "props": {
        "-decoration": "str",
        "-empty": "bool"
      }
    },
    "windowHandle": {
      "cmd": "gcl::windowHandle",
      "props": {
        "-child": "wdg"
      }
    },
    "fontDialog": {
      "cmd": "gcl::fontDialog",
      "props": {
        "-title": "str",
        "-modal": "bool"
      }
    },
    "fontDialogButton": {
      "cmd": "gcl::fontDialogButton",
      "props": {
        "-dialog": "obj",
        "-fontDesc": "ptr",
        "-useFont": "bool",
        "-useSize": "bool",
        "-onChanged": "script"
      },
      "signals": [
        "notify::font-desc"
      ]
    },
    "mediaControls": {
      "cmd": "gcl::mediaControls",
      "props": {
        "-mediaStream": "obj"
      }
    },
    "lockButton": {
      "cmd": "gcl::lockButton",
      "props": {
        "-permission": "obj"
      }
    },
    "graphicsOffload": {
      "cmd": "gcl::graphicsOffload",
      "props": {
        "-child": "wdg",
        "-enabled": "int"
      }
    },
    "treeExpander": {
      "cmd": "gcl::treeExpander",
      "props": {
        "-child": "wdg",
        "-listRow": "obj"
      }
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
        "-onAction": "script"
      },
      "cmds": [
        "component"
      ]
    },
    "card": {
      "cmd": "gcl::card",
      "props": {
        "-title": "str",
        "-subtitle": "str",
        "-child": "wdg"
      }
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
    "-onMotion"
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
    "gcl::register_uri_scheme"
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
    }
  }
}