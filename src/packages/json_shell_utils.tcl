# json_shell_utils.tcl
# General purpose Tcl module for JSON creation and parsing using Linux shell tools `jo` and `jq`.

package provide json_shell 1.0

namespace eval json_shell {

    # -------------------------------------------------------------------------
    # Initialization
    # Check for required external shell commands.
    # -------------------------------------------------------------------------
    proc init {} {
        if {[catch {exec which jo}]} {
            return -code error "Initialization failed: 'jo' command is not installed or not in PATH."
        }
        if {[catch {exec which jq}]} {
            return -code error "Initialization failed: 'jq' command is not installed or not in PATH."
        }
    }

    # Run initialization upon sourcing the file
    init

    # -------------------------------------------------------------------------
    # json_shell::create
    # -------------------------------------------------------------------------
    # Converts a Tcl dictionary into a JSON string using `jo`.
    #
    # Arguments:
    #   dictData - A standard Tcl dictionary of key-value pairs.
    #   options - Optional list of flags to pass to jo (e.g. -d. for dot-notation).
    #   auto_escape - If true (default), automatically escapes strings starting with @, %, or :
    #
    # Returns:
    #   A JSON formatted string.
    # -------------------------------------------------------------------------
    proc create {dictData {options {}} {auto_escape true}} {
        set jo_args {}
        dict for {k v} $dictData {
            if {$auto_escape} {
                if {[string match "@*" $v] || [string match "%*" $v] || [string match ":*" $v]} {
                    set v "\\$v"
                }
            }
            lappend jo_args "${k}=${v}"
        }
        
        # Safely execute `jo` with all arguments properly expanded
        set cmd [list exec jo {*}$options {*}$jo_args]
        
        if {[catch {eval $cmd} result]} {
            return -code error "json_shell::create failed: $result"
        }
        
        return $result
    }

    # -------------------------------------------------------------------------
    # json_shell::create_array
    # -------------------------------------------------------------------------
    # Converts a Tcl list into a JSON array using `jo -a`.
    #
    # Arguments:
    #   listData - A standard Tcl list of elements.
    #   options - Optional list of flags to pass to jo.
    #   auto_escape - If true (default), automatically escapes strings starting with @, %, or :
    #
    # Returns:
    #   A JSON formatted string representing the array.
    # -------------------------------------------------------------------------
    proc create_array {listData {options {}} {auto_escape true}} {
        set jo_args {}
        foreach v $listData {
            if {$auto_escape} {
                if {[string match "@*" $v] || [string match "%*" $v] || [string match ":*" $v]} {
                    set v "\\$v"
                }
            }
            lappend jo_args $v
        }

        # Safely execute `jo -a` with all list elements expanded
        set cmd [list exec jo -a {*}$options {*}$jo_args]
        
        if {[catch {eval $cmd} result]} {
            return -code error "json_shell::create_array failed: $result"
        }
        
        return $result
    }

    # -------------------------------------------------------------------------
    # json_shell::query
    # -------------------------------------------------------------------------
    # Extracts specific data from a JSON string using a `jq` filter.
    #
    # Arguments:
    #   json_string - A valid JSON string to query.
    #   jq_filter - A valid jq filter string (e.g. ".candidates[0].text").
    #
    # Returns:
    #   The raw string output from `jq`.
    # -------------------------------------------------------------------------
    proc query {json_string jq_filter} {
        if {[string trim $json_string] eq ""} { return "" }

        # Pipe the JSON string into standard input of `jq -r`
        set cmd [list exec jq -r $jq_filter << $json_string]
        
        if {[catch {eval $cmd} result]} {
            return -code error "json_shell::query failed: $result"
        }

        return $result
    }

    # -------------------------------------------------------------------------
    # json_shell::extract_file
    # -------------------------------------------------------------------------
    # Extracts a Base64 encoded string from JSON and decodes it directly to a file.
    #
    # Arguments:
    #   json_string - A valid JSON string containing base64 data.
    #   jq_filter - A jq filter pointing to the base64 string (e.g. ".image").
    #   output_path - The file path to save the decoded binary data to.
    # -------------------------------------------------------------------------
    proc extract_file {json_string jq_filter output_path} {
        if {[string trim $json_string] eq ""} { return -code error "Empty JSON" }

        # Pipe the JSON into jq to extract the base64 string natively, 
        # then pipe it to the system `base64 -d` utility to guarantee pure binary file decoding.
        # This prevents `jq` or Tcl from accidentally coercing binary data into UTF-8 text strings.
        set cmd [list exec sh -c "jq -r '$jq_filter' | base64 -d > '$output_path'" << $json_string]
        
        if {[catch {eval $cmd} result]} {
            return -code error "json_shell::extract_file failed: $result"
        }

        return $output_path
    }

    # -------------------------------------------------------------------------
    # json_shell::parse
    # -------------------------------------------------------------------------
    # Converts a JSON string into a native Tcl dictionary using `jq`.
    #
    # Arguments:
    #   json_string - A valid JSON string to parse.
    #
    # Returns:
    #   A Tcl dictionary representing the top-level keys and values.
    # -------------------------------------------------------------------------
    proc parse {json_string} {
        # Return empty dict if string is entirely empty or just whitespace
        if {[string trim $json_string] eq ""} {
            return [dict create]
        }

        # We use `jq` with the -j (join) flag to output keys and values separated by a NULL byte (\0).
        # This completely eliminates issues with newlines, spaces, or quotes inside the JSON values.
        # to_entries converts objects (and arrays to integer-keyed objects), allowing safe iteration.
        set jq_filter {to_entries? | .[]? | .key, "\u0000", (.value|tostring), "\u0000"}
        
        # We pipe the JSON string into standard input of `jq`
        set cmd [list exec jq -j $jq_filter << $json_string]
        
        if {[catch {eval $cmd} result]} {
            return -code error "json_shell::parse failed: $result"
        }

        # If result is empty, return empty dict
        if {$result eq ""} {
            return [dict create]
        }

        # The result ends with a trailing NULL byte because of the filter. Trim it off.
        set result [string trimright $result "\0"]
        
        # Split by NULL byte to get a flat list, which seamlessly casts to a Tcl dictionary.
        set dictList [split $result "\0"]
        
        return $dictList
    }

}
