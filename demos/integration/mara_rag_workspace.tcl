#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

# Add the project root to auto_path to find the Gtk4Tcl package
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
package require http
package require tls
package require json

gcl::init

# Register SSL/TLS sockets for HTTPS
::http::register https 443 [list ::tls::socket -ssl2 0 -ssl3 0 -tls1 1 -tls1.1 1 -tls1.2 1 -tls1.3 1]

# Check for Tcl Thread package
if {[catch {package require Thread} thread_err]} {
    set ::use_threads 0
} else {
    set ::use_threads 1
}

if {$::use_threads} {
    set ::worker_thread [thread::create {
        package require http
        package require tls
        
        ::http::register https 443 [list ::tls::socket -ssl2 0 -ssl3 0 -tls1 1 -tls1.1 1 -tls1.2 1 -tls1.3 1]
        
        set ::max_retries 5
        array set ::retry_counts {}
        
        proc get_mime_type {filePath} {
            set ext [string tolower [file extension $filePath]]
            switch -exact -- $ext {
                .pdf { return "application/pdf" }
                .md - .markdown { return "text/markdown" }
                .epub { return "application/epub+zip" }
                .txt { return "text/plain" }
                default { return "application/octet-stream" }
            }
        }
        
        proc build_multipart_upload {filePath displayName mimeType boundaryVar} {
            upvar 1 $boundaryVar boundary
            set boundary "TclBoundary[clock clicks]"
            
            set fp [open $filePath rb]
            set fileData [read $fp]
            close $fp
            
            set body ""
            append body "--${boundary}\r\n"
            append body "Content-Disposition: form-data; name=\"metadata\"\r\n"
            append body "Content-Type: application/json; charset=UTF-8\r\n\r\n"
            append body "{\"file\": {\"displayName\": \"${displayName}\"}}\r\n"
            
            append body "--${boundary}\r\n"
            append body "Content-Disposition: form-data; name=\"file\"\r\n"
            append body "Content-Type: ${mimeType}\r\n\r\n"
            append body "${fileData}\r\n"
            append body "--${boundary}--\r\n"
            
            return $body
        }
        
        proc upload_file {filePath apiKey mainThreadId callback {retryKey ""}} {
            set displayName [file tail $filePath]
            set mimeType [get_mime_type $filePath]
            
            set boundary ""
            if {[catch {
                set body [build_multipart_upload $filePath $displayName $mimeType boundary]
            } err]} {
                thread::send -async $mainThreadId [list {*}$callback "error" "Failed to build upload payload: $err"]
                return
            }
            
            set url "https://generativelanguage.googleapis.com/upload/v1beta/files?key=$apiKey"
            
            if {[catch {
                set token [::http::geturl $url \
                    -type "multipart/related; boundary=$boundary" \
                    -headers [list "X-Goog-Upload-Protocol" "multipart"] \
                    -query $body \
                    -timeout 60000]
                set status [::http::status $token]
                set ncode  [::http::ncode $token]
                set data   [::http::data $token]
                ::http::cleanup $token
                
                if {$status eq "ok" && ($ncode == 200 || $ncode == 201)} {
                    if {$retryKey ne ""} { array unset ::retry_counts $retryKey }
                    thread::send -async $mainThreadId [list {*}$callback "ok" $data]
                } elseif {$ncode == 429} {
                    if {$retryKey eq ""} { set retryKey "upl_${filePath}" }
                    set n [expr {[info exists ::retry_counts($retryKey)] ? $::retry_counts($retryKey) : 0}]
                    if {$n >= $::max_retries} {
                        thread::send -async $mainThreadId [list {*}$callback "error" "Upload rate limited — max retries reached."]
                        return
                    }
                    set ::retry_counts($retryKey) [expr {$n + 1}]
                    set delay_ms [expr {int((2 ** $n) * 1000 + int(rand() * 500))}]
                    after $delay_ms [list upload_file $filePath $apiKey $mainThreadId $callback $retryKey]
                } else {
                    thread::send -async $mainThreadId [list {*}$callback "error" "HTTP status $status, code $ncode. Response: $data"]
                }
            } err]} {
                thread::send -async $mainThreadId [list {*}$callback "error" "HTTP start failed: $err"]
            }
        }
        
        proc generate_content {model body apiKey mainThreadId callback {retryKey ""}} {
            set url "https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=$apiKey"
            
            if {[catch {
                set token [::http::geturl $url \
                    -type "application/json" \
                    -query $body \
                    -timeout 120000]
                set status [::http::status $token]
                set ncode  [::http::ncode $token]
                set data   [::http::data $token]
                ::http::cleanup $token
                
                if {$status eq "ok" && $ncode == 200} {
                    if {$retryKey ne ""} { array unset ::retry_counts $retryKey }
                    thread::send -async $mainThreadId [list {*}$callback "ok" $data]
                } elseif {$ncode == 429} {
                    if {$retryKey eq ""} { set retryKey "gen_call" }
                    set n [expr {[info exists ::retry_counts($retryKey)] ? $::retry_counts($retryKey) : 0}]
                    if {$n >= $::max_retries} {
                        thread::send -async $mainThreadId [list {*}$callback "error" "Rate limit exceeded after $::max_retries retries."]
                        return
                    }
                    set ::retry_counts($retryKey) [expr {$n + 1}]
                    set delay_ms [expr {int((2 ** $n) * 1000 + int(rand() * 500))}]
                    after $delay_ms [list generate_content $model $body $apiKey $mainThreadId $callback $retryKey]
                } else {
                    thread::send -async $mainThreadId [list {*}$callback "error" "HTTP status $status, code $ncode. Response: $data"]
                }
            } err]} {
                thread::send -async $mainThreadId [list {*}$callback "error" "HTTP start failed: $err"]
            }
        }
        
        thread::wait
    }]
}

# --- UI Theme (Premium Dark Mode) ---
set dark_css "
    window { background-color: #1e1e1e; }
    .header { background-color: #2b2b2c; border-bottom: 1px solid #3c3c3c; padding: 8px; }
    .sidebar { background-color: #252526; border-right: 1px solid #3c3c3c; }
    label { color: #cccccc; font-family: 'Inter', sans-serif; font-size: 0.95em; }
    .title-label { font-weight: bold; font-size: 1.05em; color: #ffffff; }
    button { background-color: #333333; color: #ffffff; border: 1px solid #444444; padding: 6px 12px; border-radius: 4px; font-weight: 500; }
    button:hover { background-color: #444444; border-color: #555555; }
    button:active { background-color: #222222; }
    button:disabled { background-color: #222222; color: #666666; border-color: #333333; }
    entry { background-color: #2d2d2d; color: #ffffff; border: 1px solid #444444; padding: 6px; border-radius: 4px; }
    entry:focus { border-color: #007acc; }
    textview text { background-color: #1e1e1e; color: #d4d4d4; font-family: 'Fira Code', 'Courier New', monospace; font-size: 1.1em; padding: 8px; }
    .console text { background-color: #151515; color: #85c46c; font-family: 'Fira Code', monospace; font-size: 0.85em; }
    listbox { background-color: transparent; }
    listbox row { padding: 4px; border-bottom: 1px solid #2d2d2d; }
    listbox row:hover { background-color: #2a2d2e; }
    paned separator { background-color: #3c3c3c; min-width: 2px; }
"

# --- Globals and Workspace State ---
set ::corpus_dir ""
set ::file_list [list]
array set ::file_status {}
array set ::file_uri {}
array set ::file_checked {}
set ::prompt_stages [list]
set ::stage_widgets [list]
set ::conversation_contents [list]

set ::is_running 0
set ::is_paused 0
set ::current_stage_idx 0
set ::queue_files [list]

set ::preset_files [list "philological_analysis.json" "book_chapter_drafting.json"]
set ::preset_names [list "Philological Analysis" "Book Chapter Drafting"]

# --- Model Configuration ---
set ::available_models [list \
    "gemini-2.5-flash" \
    "gemini-2.5-pro" \
    "gemini-2.0-flash" \
    "gemini-2.0-flash-001" \
    "gemini-2.0-flash-lite-001" \
    "gemini-2.0-flash-lite" \
    "gemini-2.5-flash-preview-tts" \
    "gemini-2.5-pro-preview-tts" \
    "gemini-flash-latest" \
    "gemini-flash-lite-latest" \
    "gemini-pro-latest" \
    "gemini-2.5-flash-lite" \
    "gemini-2.5-flash-image" \
    "gemini-3-pro-preview" \
    "gemini-3-flash-preview" \
    "gemini-3.1-pro-preview" \
    "gemini-3.1-pro-preview-customtools" \
    "gemini-3.1-flash-lite-preview" \
    "gemini-3.1-flash-lite" \
    "gemini-3-pro-image-preview" \
    "gemini-3-pro-image" \
    "gemini-3.1-flash-image-preview" \
    "gemini-3.1-flash-image" \
    "gemini-3.5-flash" \
    "gemini-3.1-flash-tts-preview" \
    "gemini-robotics-er-1.5-preview" \
    "gemini-robotics-er-1.6-preview" \
    "gemini-2.5-computer-use-preview-10-2025" \
    "gemini-embedding-001" \
    "gemini-embedding-2-preview" \
    "gemini-embedding-2" \
]
set ::selected_model "gemini-flash-latest"

# --- Retry State ---
array set ::retry_counts {}   ;# keyed by "stage_<idx>" or "upload_<file>"
set ::max_retries 5

# --- Namespace Declarations ---
namespace eval ::api {}
namespace eval ::queue {}
namespace eval ::template {}
namespace eval ::ui {}

# --- API Layer Helpers ---
proc ::api::get_mime_type {filePath} {
    set ext [string tolower [file extension $filePath]]
    switch -- $ext {
        .pdf { return "application/pdf" }
        .md - .markdown { return "text/markdown" }
        .epub { return "application/epub+zip" }
        .txt { return "text/plain" }
        default { return "application/octet-stream" }
    }
}

proc ::api::build_multipart_upload {filePath display_name mime_type boundaryVar} {
    upvar 1 $boundaryVar boundary
    set boundary "----TclGeminiUpload[expr {int(rand()*1000000)}]"
    set metadata "{\"file\": {\"displayName\": \"$display_name\"}}"
    
    set chan [open $filePath rb]
    set fileData [read $chan]
    close $chan
    
    set body ""
    append body "--${boundary}\r\n"
    append body "Content-Type: application/json; charset=UTF-8\r\n\r\n"
    append body "${metadata}\r\n"
    append body "--${boundary}\r\n"
    append body "Content-Type: ${mime_type}\r\n\r\n"
    append body "${fileData}\r\n"
    append body "--${boundary}--\r\n"
    
    return $body
}

proc ::api::upload_file {filePath apiKey callback {retryKey ""}} {
    if {$::use_threads} {
        thread::send -async $::worker_thread [list upload_file $filePath $apiKey [thread::id] [list ::api::upload_callback_bridge $callback]]
    } else {
        set displayName [file tail $filePath]
        set mimeType [::api::get_mime_type $filePath]
        
        set boundary ""
        if {[catch {
            set body [::api::build_multipart_upload $filePath $displayName $mimeType boundary]
        } err]} {
            after 0 [list {*}$callback "error" "Failed to read file: $err"]
            return
        }
        
        set url "https://generativelanguage.googleapis.com/upload/v1beta/files?key=$apiKey"
        
        if {[catch {
            ::http::geturl $url \
                -type "multipart/related; boundary=$boundary" \
                -headers [list "X-Goog-Upload-Protocol" "multipart"] \
                -query $body \
                -command [list ::api::upload_http_callback $callback $retryKey $filePath $apiKey]
        } err]} {
            after 0 [list {*}$callback "error" "HTTP start failed: $err"]
        }
    }
}

proc ::api::upload_callback_bridge {callback status data} {
    if {$status eq "ok"} {
        lassign [::api::parse_upload_response $data] parse_status result
        if {$parse_status eq "ok"} {
            after 0 [list {*}$callback "ok" $result]
        } else {
            after 0 [list {*}$callback "error" $result]
        }
    } else {
        after 0 [list {*}$callback "error" $data]
    }
}

proc ::api::upload_http_callback {callback retryKey filePath apiKey token} {
    set status [::http::status $token]
    set ncode  [::http::ncode $token]
    set data   [::http::data $token]
    ::http::cleanup $token
    
    if {$status eq "ok" && ($ncode == 200 || $ncode == 201)} {
        if {$retryKey ne ""} { array unset ::retry_counts $retryKey }
        lassign [::api::parse_upload_response $data] parse_status result
        if {$parse_status eq "ok"} {
            after 0 [list {*}$callback "ok" $result]
        } else {
            after 0 [list {*}$callback "error" $result]
        }
    } elseif {$ncode == 429} {
        if {$retryKey eq ""} { set retryKey "upl_[clock milliseconds]" }
        set n [expr {[info exists ::retry_counts($retryKey)] ? $::retry_counts($retryKey) : 0}]
        if {$n >= $::max_retries} {
            after 0 [list {*}$callback "error" "Upload rate limited — max retries reached."]
            return
        }
        set ::retry_counts($retryKey) [expr {$n + 1}]
        set delay_ms [expr {int((2 ** $n) * 1000 + int(rand() * 500))}]
        ::ui::log "Upload rate limited (429). Retry [expr {$n+1}]/$::max_retries in [expr {$delay_ms/1000.0}]s..."
        after $delay_ms [list ::api::upload_file $filePath $apiKey $callback $retryKey]
    } else {
        after 0 [list {*}$callback "error" "HTTP status $status, code $ncode. Response: $data"]
    }
}

proc ::api::parse_upload_response {jsonStr} {
    if {[catch {
        set d [json::json2dict $jsonStr]
        set file [dict get $d file]
        set name [dict get $file name]
        set uri [dict get $file uri]
        dict create name $name uri $uri
    } result]} {
        return [list "error" "Failed to parse upload response: $result\nRaw: $jsonStr"]
    }
    return [list "ok" $result]
}

proc ::api::build_generate_payload {contents {temperature 0.4} {maxOutputTokens 8192}} {
    set content_items [list]
    foreach c $contents {
        set role [dict get $c role]
        set parts [dict get $c parts]
        
        set part_items [list]
        foreach p $parts {
            if {[dict exists $p fileData]} {
                set fd [dict get $p fileData]
                set mime [dict get $fd mimeType]
                set uri [dict get $fd fileUri]
                lappend part_items "{\"fileData\": {\"mimeType\": \"$mime\", \"fileUri\": \"$uri\"}}"
            } elseif {[dict exists $p text]} {
                set txt [dict get $p text]
                set txt [string map [list "\\" "\\\\" "\"" "\\\"" "\n" "\\n" "\r" "\\r" "\t" "\\t"] $txt]
                lappend part_items "{\"text\": \"$txt\"}"
            }
        }
        set parts_json [join $part_items ", "]
        lappend content_items "{\"role\": \"$role\", \"parts\": \[$parts_json\]}"
    }
    set contents_json [join $content_items ", "]
    return "{\"contents\": \[$contents_json\], \"generationConfig\": {\"temperature\": $temperature, \"maxOutputTokens\": $maxOutputTokens}}"
}

proc ::api::generate_content {contents apiKey callback {retryKey ""}} {
    set stage [lindex $::prompt_stages $::current_stage_idx]
    set temp 0.4
    set maxTok 8192
    if {[dict exists $stage temperature]} { set temp  [dict get $stage temperature] }
    if {[dict exists $stage maxTokens]}   { set maxTok [dict get $stage maxTokens] }
    set body [::api::build_generate_payload $contents $temp $maxTok]
    set model $::selected_model
    
    if {$::use_threads} {
        thread::send -async $::worker_thread [list generate_content $model $body $apiKey [thread::id] [list ::api::generate_callback_bridge $callback]]
    } else {
        set url "https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=$apiKey"
        if {[catch {
            ::http::geturl $url \
                -type "application/json" \
                -query $body \
                -command [list ::api::generate_http_callback $callback $retryKey $contents $apiKey]
        } err]} {
            after 0 [list {*}$callback "error" "HTTP start failed: $err"]
        }
    }
}

proc ::api::generate_callback_bridge {callback status data} {
    if {$status eq "ok"} {
        lassign [::api::parse_generate_response $data] parse_status result
        if {$parse_status eq "ok"} {
            after 0 [list {*}$callback "ok" $result]
        } else {
            after 0 [list {*}$callback "error" $result]
        }
    } else {
        after 0 [list {*}$callback "error" $data]
    }
}

proc ::api::generate_http_callback {callback retryKey contents apiKey token} {
    set status [::http::status $token]
    set ncode  [::http::ncode $token]
    set data   [::http::data $token]
    ::http::cleanup $token
    
    if {$status eq "ok" && $ncode == 200} {
        if {$retryKey ne ""} { array unset ::retry_counts $retryKey }
        lassign [::api::parse_generate_response $data] parse_status result
        if {$parse_status eq "ok"} {
            after 0 [list {*}$callback "ok" $result]
        } else {
            after 0 [list {*}$callback "error" $result]
        }
    } elseif {$ncode == 429} {
        if {$retryKey eq ""} { set retryKey "gen_[clock milliseconds]" }
        set n [expr {[info exists ::retry_counts($retryKey)] ? $::retry_counts($retryKey) : 0}]
        if {$n >= $::max_retries} {
            after 0 [list {*}$callback "error" "Rate limit exceeded after $::max_retries retries. Last response: $data"]
            return
        }
        set ::retry_counts($retryKey) [expr {$n + 1}]
        set delay_ms [expr {int((2 ** $n) * 1000 + int(rand() * 500))}]
        ::ui::log "Rate limited (429). Retry [expr {$n+1}]/$::max_retries in [expr {$delay_ms/1000.0}]s..."
        after $delay_ms [list ::api::generate_content $contents $apiKey $callback $retryKey]
    } else {
        after 0 [list {*}$callback "error" "HTTP status $status, code $ncode. Response: $data"]
    }
}

proc ::api::parse_generate_response {jsonStr} {
    if {[catch {
        set d [json::json2dict $jsonStr]
        set candidates [dict get $d candidates]
        set firstCandidate [lindex $candidates 0]
        set content [dict get $firstCandidate content]
        set parts [dict get $content parts]
        set firstPart [lindex $parts 0]
        dict get $firstPart text
    } result]} {
        return [list "error" "Failed to parse API response: $result\nRaw: $jsonStr"]
    }
    return [list "ok" $result]
}

# --- Template Ingestion & Parsing Helpers ---
proc ::template::load {filename} {
    set fp [open $filename r]
    set jsonStr [read $fp]
    close $fp
    
    set d [json::json2dict $jsonStr]
    set template_name [dict get $d template_name]
    set stages_raw [dict get $d stages]
    
    set stages [list]
    foreach s $stages_raw {
        lappend stages [dict create \
            name [dict get $s name] \
            prompt [dict get $s prompt] \
            inject [dict get $s inject]]
    }
    return [list $template_name $stages]
}

# Serialise current stages back to JSON and write to disk
proc ::template::save {filename template_name stages} {
    set stage_items [list]
    foreach s $stages {
        set n   [string map [list "\\" "\\\\" "\"" "\\\"" "\n" "\\n"] [dict get $s name]]
        set p   [string map [list "\\" "\\\\" "\"" "\\\"" "\n" "\\n"] [dict get $s prompt]]
        set inj [expr {[dict get $s inject] ? "true" : "false"}]
        lappend stage_items "  \{\n    \"name\": \"$n\",\n    \"prompt\": \"$p\",\n    \"inject\": $inj\n  \}"
    }
    set tn  [string map [list "\\" "\\\\" "\"" "\\\""] $template_name]
    set json "\{\n  \"template_name\": \"$tn\",\n  \"stages\": \[\n[join $stage_items ",\n"]\n  \]\n\}\n"
    set fp [open $filename w]
    fconfigure $fp -encoding utf-8
    puts -nonewline $fp $json
    close $fp
}

# --- Queue Runner Management ---
proc ::queue::start_upload {} {
    if {!$::is_running} {
        set ::is_running 1
        ::ui::update_buttons
    }
    set ::queue_files [list]
    foreach f $::file_list {
        if {$::file_checked($f) && $::file_status($f) ne "uploaded"} {
            lappend ::queue_files $f
        }
    }
    # Update progress label
    set total [llength $::queue_files]
    set done  [expr {[llength $::file_list] - $total}]
    ::ui::update_corpus_badge
    if {[llength $::queue_files] == 0} {
        ::queue::start_stages
        return
    }
    ::queue::upload_next
}

proc ::queue::upload_next {} {
    if {!$::is_running} return
    if {$::is_paused} return
    
    if {[llength $::queue_files] == 0} {
        ::queue::start_stages
        return
    }
    
    set f [lindex $::queue_files 0]
    set ::queue_files [lrange $::queue_files 1 end]
    
    set ::file_status($f) "uploading"
    ::ui::update_file_status_label $f
    ::ui::log "Uploading file: $f..."
    
    set filePath [file join $::corpus_dir $f]
    set apiKey [::ui::get_api_key]
    
    ::api::upload_file $filePath $apiKey [list ::queue::upload_callback $f] "upl_$f"
}

proc ::queue::upload_callback {f status result} {
    if {!$::is_running} return
    
    if {$status eq "ok"} {
        set ::file_status($f) "uploaded"
        set ::file_uri($f) [dict get $result uri]
        ::ui::log "Uploaded: [file tail $f]"
    } else {
        set ::file_status($f) "error"
        ::ui::log "Upload error ([file tail $f]): $result"
    }
    ::ui::update_file_status_label $f
    ::ui::update_corpus_badge
    
    if {$::is_paused} return
    after 100 ::queue::upload_next
}

proc ::queue::start_stages {} {
    set ::current_stage_idx 0
    set ::conversation_contents [list]
    ::ui::log "Staged uploads completed. Starting Prompt Pipeline execution..."
    ::queue::run_stage_next
}

proc ::queue::run_stage_next {} {
    if {!$::is_running} return
    if {$::is_paused} return
    
    if {$::current_stage_idx >= [llength $::prompt_stages]} {
        ::ui::log "Queue pipeline execution completed successfully."
        set ::is_running 0
        ::ui::update_buttons
        return
    }
    
    set stage [lindex $::prompt_stages $::current_stage_idx]
    set name [dict get $stage name]
    set prompt [dict get $stage prompt]
    set inject [dict get $stage inject]
    
    ::ui::log "Running stage [expr {$::current_stage_idx + 1}]/[llength $::prompt_stages]: $name"
    
    set parts [list]
    
    # If inject is false (fresh turn), we reset the conversation contents to just include files + prompt
    if {!$inject} {
        set ::conversation_contents [list]
        foreach f $::file_list {
            if {$::file_checked($f) && [info exists ::file_uri($f)]} {
                set mimeType [::api::get_mime_type $f]
                lappend parts [dict create fileData [dict create mimeType $mimeType fileUri $::file_uri($f)]]
            }
        }
    }
    
    # Append the stage prompt text
    lappend parts [dict create text $prompt]
    
    # Add the user turn to contents
    lappend ::conversation_contents [dict create role "user" parts $parts]
    
    set apiKey [::ui::get_api_key]
    set retryKey "stage_$::current_stage_idx"
    ::api::generate_content $::conversation_contents $apiKey [list ::queue::stage_callback $name] $retryKey
}

proc ::queue::stage_callback {name status result} {
    if {!$::is_running} return
    
    if {$status eq "ok"} {
        ::ui::log "Stage '$name' completed."
        
        # Append the model response to the conversation history
        lappend ::conversation_contents [dict create role "model" parts [list [dict create text $result]]]
        
        # Append the response to the editor text view
        ::ui::append_draft "\n\n### STAGE: $name\n\n$result"
        
        incr ::current_stage_idx
        if {$::is_paused} return
        after 1000 ::queue::run_stage_next
    } else {
        ::ui::log "Error in Stage '$name': $result"
        set ::is_running 0
        ::ui::update_buttons
    }
}

# --- UI Callback Handlers ---
proc ::ui::get_api_key {} {
    return [string trim [$::ent_api_key get]]
}

proc ::ui::log {msg} {
    set timestamp [clock format [clock seconds] -format "%H:%M:%S"]
    set formatted_msg "\[$timestamp\] $msg\n"
    # Guard: console may not yet exist during early initialisation
    if {[info exists ::txt_console] && [info commands $::txt_console] ne ""} {
        $::txt_console insert "end" $formatted_msg
        $::txt_console setCursor "end"
    } else {
        puts stderr $formatted_msg
    }
}

proc ::ui::append_draft {text} {
    $::txt_draft insert "end" $text
    $::txt_draft setCursor "end"
}

proc ::ui::browse_corpus_dir {} {
    set path [gcl::fileDialog -parent $::win -title "Select Corpus Directory" -action selectFolder]
    if {$path ne ""} {
        ::ui::on_corpus_dir_selected $path
    }
}

proc ::ui::on_corpus_dir_selected {path} {
    if {$path eq ""} return
    $::ent_corpus_dir set $path
    set ::corpus_dir $path
    ::ui::load_corpus_dir
    ::ui::save_config
}

proc ::ui::load_corpus_dir {} {
    if {$::corpus_dir eq "" || ![file isdirectory $::corpus_dir]} {
        ::ui::log "Invalid corpus directory: $::corpus_dir"
        return
    }
    
    # Destroy existing file list row widgets
    foreach f [array names ::lbl_file_status] {
        catch { $::lbl_file_row($f) destroy }
    }
    array unset ::lbl_file_row
    array unset ::lbl_file_status
    array unset ::chk_file_select
    
    set ::file_list [list]
    # Glob for pdf, md, epub, txt files
    foreach ext {pdf md epub txt} {
        foreach f [glob -nocomplain -tails -directory $::corpus_dir "*.$ext"] {
            lappend ::file_list $f
        }
    }
    set ::file_list [lsort -dictionary $::file_list]
    
    # Redraw file list in UI
    foreach f $::file_list {
        if {![info exists ::file_status($f)]} {
            set ::file_status($f) "pending"
        }
        if {![info exists ::file_checked($f)]} {
            set ::file_checked($f) 1
        }
        
        set row_box [gcl::box -orientation horizontal -spacing 8 -style "box { padding: 4px; }"]
        
        set chk [gcl::checkButton -text $f -active $::file_checked($f) -onToggled [list apply {{f val} {
            set ::file_checked($f) $val
        }} $f %v]]
        
        set lbl_status [gcl::label -useMarkup 1]
        
        $row_box add $chk -expand 1 -fill 1
        $row_box add $lbl_status
        $::files_box add $row_box
        
        set ::lbl_file_row($f) $row_box
        set ::lbl_file_status($f) $lbl_status
        set ::chk_file_select($f) $chk
        
        ::ui::update_file_status_label $f
    }
    
    ::ui::update_corpus_badge
    ::ui::log "Loaded [llength $::file_list] source files from $::corpus_dir"
}

proc ::ui::update_corpus_badge {} {
    if {![info exists ::lbl_corpus_badge]} return
    if {[info commands $::lbl_corpus_badge] eq ""} return
    set total    [llength $::file_list]
    set uploaded 0
    set checked  0
    foreach f $::file_list {
        if {$::file_checked($f)} { incr checked }
        if {[info exists ::file_status($f)] && $::file_status($f) eq "uploaded"} { incr uploaded }
    }
    $::lbl_corpus_badge configure -text "${checked} selected  •  ${uploaded}/${total} staged"
}

proc ::ui::corpus_select_all {active} {
    foreach f $::file_list {
        set ::file_checked($f) $active
        if {[info exists ::chk_file_select($f)] && [info commands $::chk_file_select($f)] ne ""} {
            $::chk_file_select($f) configure -active $active
        }
    }
    ::ui::update_corpus_badge
}

proc ::ui::corpus_reset_status {} {
    foreach f $::file_list {
        if {$::file_status($f) ne "uploading"} {
            set ::file_status($f) "pending"
            array unset ::file_uri $f
            ::ui::update_file_status_label $f
        }
    }
    ::ui::update_corpus_badge
    ::ui::log "Upload status reset. Files will be re-uploaded on next run."
}

proc ::ui::update_file_status_label {f} {
    if {![info exists ::lbl_file_status($f)]} return
    set lbl $::lbl_file_status($f)
    set status $::file_status($f)
    switch -- $status {
        pending {
            $lbl configure -text "<span foreground='#cccccc'>Pending</span>"
        }
        uploading {
            $lbl configure -text "<span foreground='#569cd6'>Uploading...</span>"
        }
        uploaded {
            $lbl configure -text "<span foreground='#85c46c'>Ready</span>"
        }
        error {
            $lbl configure -text "<span foreground='#d16969'>Error</span>"
        }
    }
}

proc ::ui::save_stage_inputs {} {
    set updated_stages [list]
    for {set i 0} {$i < [llength $::stage_widgets]} {incr i} {
        set w_dict     [lindex $::stage_widgets $i]
        set entry_name [dict get $w_dict name_entry]
        set txt_prompt [dict get $w_dict prompt_txt]
        set chk_inject [dict get $w_dict inject_chk]
        set spn_temp   [dict get $w_dict temp_spin]
        set spn_maxtok [dict get $w_dict maxtok_spin]
        
        set name    [$entry_name get]
        set prompt  [$txt_prompt get]
        set inject  [$chk_inject cget -active]
        set temp    [$spn_temp   cget -value]
        set maxTok  [expr {int([$spn_maxtok cget -value])}]
        
        lappend updated_stages [dict create name $name prompt $prompt inject $inject \
            temperature $temp maxTokens $maxTok]
    }
    set ::prompt_stages $updated_stages
}

proc ::ui::redraw_stages {} {
    # Destroy existing stage widgets
    foreach w_dict $::stage_widgets {
        catch { [dict get $w_dict top_box] destroy }
    }
    set ::stage_widgets [list]
    
    for {set i 0} {$i < [llength $::prompt_stages]} {incr i} {
        set stage  [lindex $::prompt_stages $i]
        set name   [dict get $stage name]
        set prompt [dict get $stage prompt]
        set inject [dict get $stage inject]
        set temp   [expr {[dict exists $stage temperature] ? [dict get $stage temperature] : 0.4}]
        set maxTok [expr {[dict exists $stage maxTokens]   ? [dict get $stage maxTokens]   : 8192}]
        
        set sbox [gcl::box -orientation vertical -spacing 6 \
            -style "box { border-bottom: 1px solid #3c3c3c; padding: 10px 0; }"]
        
        # --- Row 1: stage number, name entry, inject toggle, remove button ---
        set header [gcl::box -orientation horizontal -spacing 6]
        set lbl_num    [gcl::label -text "Stage [expr {$i + 1}]:" \
            -style "label { font-weight: bold; }"]
        set entry_name [gcl::entry -placeholder "Stage Name" -hexpand 1]
        $entry_name set $name
        set chk_inject [gcl::checkButton -text "Inject Previous" -active $inject]
        set btn_remove [gcl::button -text "✕" -onClicked [list ::ui::remove_stage $i]]
        $header add $lbl_num
        $header add $entry_name -expand 1 -fill 1
        $header add $chk_inject
        $header add $btn_remove
        
        # --- Row 2: generationConfig sliders ---
        set cfg_row [gcl::box -orientation horizontal -spacing 8]
        set lbl_temp [gcl::label -text "Temp:"]
        set spn_temp [gcl::spinButton -lower 0.0 -upper 2.0 -step 0.05 -digits 2 -value $temp \
            -widthRequest 75]
        set lbl_maxtok [gcl::label -text "Max tokens:"]
        set spn_maxtok [gcl::spinButton -lower 256 -upper 32768 -step 256 -digits 0 -value $maxTok \
            -widthRequest 90]
        $cfg_row add $lbl_temp
        $cfg_row add $spn_temp
        $cfg_row add $lbl_maxtok
        $cfg_row add $spn_maxtok
        
        # --- Row 3: prompt text area ---
        set prompt_scroll [gcl::scrolledWindow -heightRequest 100 -hexpand 1]
        set txt_prompt [gcl::text -wrapMode word]
        $txt_prompt set $prompt
        $prompt_scroll add $txt_prompt -expand 1 -fill 1
        
        $sbox add $header
        $sbox add $cfg_row
        $sbox add $prompt_scroll -expand 1 -fill 1
        $::stages_box add $sbox
        
        lappend ::stage_widgets [dict create \
            top_box    $sbox      \
            name_entry $entry_name \
            prompt_txt $txt_prompt \
            inject_chk $chk_inject \
            temp_spin  $spn_temp   \
            maxtok_spin $spn_maxtok]
    }
}

proc ::ui::add_new_stage {} {
    ::ui::save_stage_inputs
    lappend ::prompt_stages [dict create name "New Stage" prompt "" inject 1 \
        temperature 0.4 maxTokens 8192]
    ::ui::redraw_stages
}

proc ::ui::remove_stage {idx} {
    ::ui::save_stage_inputs
    set ::prompt_stages [lreplace $::prompt_stages $idx $idx]
    ::ui::redraw_stages
}

proc ::ui::on_template_preset_selected {} {
    set idx [$::combo_presets cget -active]
    if {$idx == -1} return
    
    ::ui::save_stage_inputs
    
    set preset_file [lindex $::preset_files $idx]
    set filePath [file join [file dirname [info script]] mara_templates $preset_file]
    
    if {[file exists $filePath]} {
        lassign [::template::load $filePath] template_name stages
        set ::prompt_stages $stages
        ::ui::redraw_stages
        ::ui::log "Loaded template preset: $template_name"
    } else {
        ::ui::log "Template preset file not found: $filePath"
    }
}

proc ::ui::on_execute_queue {} {
    if {$::is_running} {
        ::ui::log "Queue is already running."
        return
    }
    
    ::ui::save_stage_inputs
    
    set apiKey [::ui::get_api_key]
    if {$apiKey eq ""} {
        ::ui::log "ERROR: API Key is required to run the queue."
        return
    }
    
    if {[llength $::prompt_stages] == 0} {
        ::ui::log "ERROR: No prompt stages configured in the pipeline."
        return
    }
    
    set checked_count 0
    foreach f $::file_list {
        if {$::file_checked($f)} {
            incr checked_count
        }
    }
    if {$checked_count == 0} {
        ::ui::log "ERROR: No corpus files checked for processing."
        return
    }
    
    ::ui::log "Starting execution queue..."
    ::ui::save_config
    
    set ::is_paused 0
    ::queue::start_upload
}

proc ::ui::on_pause_queue {} {
    if {!$::is_running} {
        ::ui::log "Queue is not running."
        return
    }
    if {$::is_paused} {
        set ::is_paused 0
        ::ui::log "Resuming queue..."
        $::btn_pause configure -text "Pause ⏸"
        ::ui::update_buttons
        if {$::current_stage_idx == 0 && [info exists ::queue_files]} {
            ::queue::upload_next
        } else {
            ::queue::run_stage_next
        }
    } else {
        set ::is_paused 1
        ::ui::log "Queue paused."
        $::btn_pause configure -text "Resume ▶"
    }
}

proc ::ui::update_buttons {} {
    if {$::is_running} {
        $::btn_execute configure -sensitive 0
        $::btn_pause configure -sensitive 1
    } else {
        $::btn_execute configure -sensitive 1
        $::btn_pause configure -sensitive 0
        $::btn_pause configure -text "Pause ⏸"
    }
}

proc ::ui::on_save_draft {} {
    set path [gcl::fileDialog -parent $::win -title "Save Draft As" -action save]
    if {$path ne ""} {
        ::ui::on_save_draft_selected $path
    }
}

proc ::ui::on_save_draft_selected {path} {
    if {$path eq ""} return
    set text [$::txt_draft get]
    if {[catch {
        set fp [open $path w]
        puts -nonewline $fp $text
        close $fp
        ::ui::log "Draft saved successfully to: $path"
    } err]} {
        ::ui::log "Failed to save draft: $err"
    }
}

proc ::ui::on_clear_draft {} {
    $::txt_draft set ""
    ::ui::log "Draft editor cleared."
}

proc ::ui::on_pull_selection {} {
    if {[catch {
        set sel [gcl::selection get]
        if {$sel ne ""} {
            ::ui::append_draft "\n\n$sel"
            ::ui::log "Pulled selection from clipboard."
        } else {
            ::ui::log "No selection found in clipboard/primary selection."
        }
    } err]} {
        ::ui::log "Error pulling selection: $err"
    }
}

# --- Configuration Persistence ---
proc ::ui::save_config {} {
    set d [list \
        api_key    [::ui::get_api_key] \
        corpus_dir $::corpus_dir \
        model      $::selected_model \
    ]
    catch {
        set fp [open [file join [file dirname [info script]] .mara_workspace_config] w]
        puts -nonewline $fp $d
        close $fp
    }
}

proc ::ui::load_config {} {
    set configFile [file join [file dirname [info script]] .mara_workspace_config]
    if {[file exists $configFile]} {
        catch {
            set fp [open $configFile r]
            set d [read $fp]
            close $fp
            foreach {k v} $d {
                if {$k eq "api_key"} {
                    $::ent_api_key set $v
                } elseif {$k eq "corpus_dir"} {
                    set ::corpus_dir $v
                    $::ent_corpus_dir set $v
                    ::ui::load_corpus_dir
                } elseif {$k eq "model"} {
                    set ::selected_model $v
                    set idx [lsearch -exact $::available_models $v]
                    if {$idx >= 0} { $::combo_model configure -active $idx }
                }
            }
        }
    }
}

# --- New UI Handlers ---

proc ::ui::on_model_changed {} {
    set idx [$::combo_model cget -active]
    if {$idx < 0} return
    set ::selected_model [lindex $::available_models $idx]
    ::ui::log "Model set to: $::selected_model"
}

proc ::ui::on_save_template {} {
    ::ui::save_stage_inputs
    if {[llength $::prompt_stages] == 0} {
        ::ui::log "No stages to save."
        return
    }
    set path [gcl::fileDialog -parent $::win -title "Save Template As" -action save]
    if {$path ne ""} {
        ::ui::on_save_template_selected $path
    }
}

proc ::ui::on_save_template_selected {path} {
    if {$path eq ""} return
    # Ensure .json extension
    if {[file extension $path] ne ".json"} { append path ".json" }
    set template_name [file rootname [file tail $path]]
    if {[catch {
        ::template::save $path $template_name $::prompt_stages
        ::ui::log "Template saved: $path"
    } err]} {
        ::ui::log "Failed to save template: $err"
    }
}

proc ::ui::on_load_template {} {
    set path [gcl::fileDialog -parent $::win -title "Load Template" \
        -action open \
        -fileFilters {{"JSON Templates" {*.json}}}]
    if {$path ne ""} {
        ::ui::on_load_template_selected $path
    }
}

proc ::ui::on_load_template_selected {path} {
    if {$path eq ""} return
    if {[catch {
        lassign [::template::load $path] template_name stages
        ::ui::save_stage_inputs
        set ::prompt_stages $stages
        ::ui::redraw_stages
        ::ui::log "Loaded template: $template_name ($path)"
    } err]} {
        ::ui::log "Failed to load template: $err"
    }
}

proc ::ui::update_counter {} {
    if {![info exists ::lbl_counter] || [info commands $::lbl_counter] eq ""} return
    if {![info exists ::txt_draft] || [info commands $::txt_draft] eq ""} return
    set text [$::txt_draft get]
    set chars [string length $text]
    set words [regexp -all {\S+} $text]
    set lines [$::txt_draft getLineCount]
    $::lbl_counter configure -text "Lines: $lines  •  Words: $words  •  Chars: $chars"
    after 2000 ::ui::update_counter
}

# --- Interface Main Builder ---
proc ::ui::init {} {
puts [info level 0]
    set ::win [gcl::window -title "M\u0100RA Desktop AI Orchestration \u0026 RAG Workspace" -width 1250 -height 800]
    $::win configure -style $::dark_css
    $::win configure -onClose { ::ui::save_config; exit }
    
    set main_box [gcl::box -orientation vertical -spacing 0 -hexpand 1 -vexpand 1]
    $::win add $main_box
    
    # 1. Header Toolbar
    set tbar [gcl::box -orientation horizontal -spacing 10 -styleClass "header"]
    $main_box add $tbar -expand 0 -fill 1
    
    set lbl_dir [gcl::label -text "Corpus Directory:"]
    set ::ent_corpus_dir [gcl::entry -placeholder "No directory selected" -widthRequest 240]
    set btn_browse [gcl::button -text "Browse..." -onClicked {::ui::browse_corpus_dir} ]
    
    set lbl_key [gcl::label -text "API Key:"]
    set ::ent_api_key [gcl::entry -placeholder "Enter API Key" -visibility 1 -widthRequest 200]
    
    set lbl_model [gcl::label -text "Model:"]
    set ::combo_model [gcl::comboBox]
    foreach m $::available_models {
        $::combo_model append $m
    }
    set default_idx [lsearch -exact $::available_models $::selected_model]
    $::combo_model configure -active [expr {$default_idx >= 0 ? $default_idx : 0}]
    # Connect the signal AFTER setting initial value so it doesn't fire prematurely
    $::combo_model configure -onChanged ::ui::on_model_changed
    
    set filler [gcl::box -orientation horizontal -hexpand 1]
    
    set ::btn_execute [gcl::button -text "Execute Queue \u25B6" -onClicked ::ui::on_execute_queue]
    set ::btn_pause [gcl::button -text "Pause \u23F8" -onClicked ::ui::on_pause_queue]
    $::btn_pause configure -sensitive 0
    
    $tbar add $lbl_dir
    $tbar add $::ent_corpus_dir
    $tbar add $btn_browse
    $tbar add $lbl_key
    $tbar add $::ent_api_key
    $tbar add $lbl_model
    $tbar add $::combo_model
    $tbar add $filler
    $tbar add $::btn_execute
    $tbar add $::btn_pause
    
    # 2. Main Paned Layout (3 Panes nested)
    set pane_main [gcl::paned -orientation horizontal -hexpand 1 -vexpand 1 -position 0.25]
    $main_box add $pane_main -expand 1 -fill 1
    
    set pane_right [gcl::paned -orientation horizontal -hexpand 1 -vexpand 1 -position 0.47]
    
    # 2.1 Left Pane (Corpus & Queue Console) — added FIRST = start child
    set left_box [gcl::box -orientation vertical -spacing 10 -margin 8 -widthRequest 260]
    $pane_main add $left_box
    # Right compound pane added SECOND = end child
    $pane_main add $pane_right
    
    set lbl_left_title [gcl::label -text "<b>CORPUS &amp; UPLOAD QUEUE</b>" -useMarkup 1 -halign start -styleClass "title-label"]
    
    # Corpus management control bar
    set corpus_ctrl [gcl::box -orientation horizontal -spacing 4]
    set ::lbl_corpus_badge [gcl::label \
        -text "0 selected  \u2022  0/0 staged" \
        -hexpand 1 -halign start \
        -style "label { color: #888888; font-size: 0.82em; }"]
    set btn_sel_all  [gcl::button -text "All"  -onClicked {::ui::corpus_select_all 1} \
        -style "button { padding: 2px 7px; font-size: 0.80em; }"]
    set btn_sel_none [gcl::button -text "None" -onClicked {::ui::corpus_select_all 0} \
        -style "button { padding: 2px 7px; font-size: 0.80em; }"]
    set btn_reset_upl [gcl::button -text "\u21BA Reset" -onClicked ::ui::corpus_reset_status \
        -style "button { padding: 2px 7px; font-size: 0.80em; }"]
    $corpus_ctrl add $::lbl_corpus_badge -expand 1 -fill 1
    $corpus_ctrl add $btn_sel_all
    $corpus_ctrl add $btn_sel_none
    $corpus_ctrl add $btn_reset_upl
    
    set scr_files [gcl::scrolledWindow -hexpand 1 -vexpand 1]
    set ::files_box [gcl::box -orientation vertical -spacing 4]
    $scr_files add $::files_box -expand 1 -fill 1
    
    set lbl_log_title [gcl::label -text "<b>LOG CONSOLE</b>" -useMarkup 1 -halign start -styleClass "title-label"]
    set scr_console [gcl::scrolledWindow -heightRequest 180 -hexpand 1]
    set ::txt_console [gcl::text -wrapMode word -styleClass "console"]
    $scr_console add $::txt_console -expand 1 -fill 1
    
    $left_box add $lbl_left_title
    $left_box add $corpus_ctrl -expand 0 -fill 1
    $left_box add $scr_files -expand 1 -fill 1
    $left_box add $lbl_log_title
    $left_box add $scr_console
    
    # 2.2 Middle Pane (Prompt Stage Configuration)
    set middle_box [gcl::box -orientation vertical -spacing 10 -margin 8]
    $pane_right add $middle_box
    
    set mid_header [gcl::box -orientation horizontal -spacing 6]
    set lbl_mid_title [gcl::label -text "<b>PROMPT PIPELINE STAGES</b>" -useMarkup 1 -halign start -hexpand 1 -styleClass "title-label"]
    set btn_add_stage [gcl::button -text "+ Add Stage" -onClicked ::ui::add_new_stage]
    $mid_header add $lbl_mid_title
    $mid_header add $btn_add_stage
    
    set preset_row [gcl::box -orientation horizontal -spacing 6]
    set lbl_preset [gcl::label -text "Preset:"]
    set ::combo_presets [gcl::comboBox -onChanged ::ui::on_template_preset_selected]
    foreach name $::preset_names {
        $::combo_presets append $name
    }
    $preset_row add $lbl_preset
    $preset_row add $::combo_presets -expand 1 -fill 1
    
    set tpl_row [gcl::box -orientation horizontal -spacing 6]
    set btn_save_tpl [gcl::button -text "↓ Save Template" -onClicked ::ui::on_save_template]
    set btn_load_tpl [gcl::button -text "↑ Load Template" -onClicked ::ui::on_load_template]
    $tpl_row add $btn_save_tpl -expand 1 -fill 1
    $tpl_row add $btn_load_tpl -expand 1 -fill 1
    
    set scr_stages [gcl::scrolledWindow -hexpand 1 -vexpand 1]
    set ::stages_box [gcl::box -orientation vertical -spacing 8]
    $scr_stages add $::stages_box -expand 1 -fill 1


    
    $middle_box add $mid_header
    $middle_box add $preset_row
    $middle_box add $tpl_row
    $middle_box add $scr_stages -expand 1 -fill 1
    
    # 2.3 Right Pane (Draft Editor)
    set right_box [gcl::box -orientation vertical -spacing 10 -margin 8]
    $pane_right add $right_box
    
    set right_header [gcl::box -orientation horizontal -spacing 8]
    set lbl_right_title [gcl::label -text "<b>DRAFT EDITOR (MARKDOWN)</b>" -useMarkup 1 -halign start -hexpand 1 -styleClass "title-label"]
    set btn_pull [gcl::button -text "\u23EC Pull Selection" -onClicked ::ui::on_pull_selection]
    set btn_clear [gcl::button -text "\u2715 Clear" -onClicked ::ui::on_clear_draft]
    set btn_save [gcl::button -text "\u2193 Save Draft" -onClicked ::ui::on_save_draft]
    
    $right_header add $lbl_right_title
    $right_header add $btn_pull
    $right_header add $btn_clear
    $right_header add $btn_save
    
    set scr_editor [gcl::scrolledWindow -hexpand 1 -vexpand 1]
    set ::txt_draft [gcl::sourceView -wrapMode word -showLineNumbers 1 -highlightCurrentLine 1 -autoIndent 1 -monospace 1 -hexpand 1 -vexpand 1]
    #set ::txt_draft [gcl::text]
    
    $::txt_draft loadLanguage "markdown"
    $scr_editor add $::txt_draft -expand 1 -fill 1
    
    # Draft footer: live word/char counter
    set draft_footer [gcl::box -orientation horizontal -spacing 0 \
        -style "box { background-color: #252526; border-top: 1px solid #3c3c3c; padding: 3px 8px; }"]
    set ::lbl_counter [gcl::label -text "Lines: 0  •  Words: 0  •  Chars: 0" \
        -style "label { color: #888888; font-size: 0.80em; font-family: 'Fira Code', monospace; }" \
        -halign start -hexpand 1]
    $draft_footer add $::lbl_counter -expand 1 -fill 1
    
    $right_box add $right_header
    $right_box add $scr_editor -expand 1 -fill 1
    $right_box add $draft_footer -expand 0 -fill 1
    
    $::win show
 
    # Defer configuration loading until after the main event loop is active
    after 100 {
        ::ui::load_config
        $::combo_presets configure -active 0
        
        # Start live counter loop
        after 2000 ::ui::update_counter
        
        if {$::use_threads} {
            ::ui::log "Workspace initialized successfully. Multithreaded background worker ACTIVE. Model: $::selected_model"
        } else {
            ::ui::log "Workspace initialized successfully. Single-threaded async FALLBACK. Model: $::selected_model"
        }
        puts RUNNING!
    }
}

::ui::init
gcl::mainLoop
