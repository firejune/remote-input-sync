import Carbon
import Foundation

// input-source-switcher (issw)
// Usage:
//   issw          - Print current input source ID
//   issw <id>     - Switch to specified input source
//   issw list     - List all available input sources

func getCurrentInputSource() -> String? {
    guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return nil }
    guard let id = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return nil }
    return Unmanaged<CFString>.fromOpaque(id).takeUnretainedValue() as String
}

func listInputSources() {
    guard let sources = TISCreateInputSourceList(nil, false)?.takeRetainedValue() as? [TISInputSource] else { return }
    for source in sources {
        guard let idPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { continue }
        let id = Unmanaged<CFString>.fromOpaque(idPtr).takeUnretainedValue() as String

        guard let categoryPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceCategory) else { continue }
        let category = Unmanaged<CFString>.fromOpaque(categoryPtr).takeUnretainedValue() as String
        guard category == (kTISCategoryKeyboardInputSource as String) else { continue }

        var selectableStr = ""
        if let selectablePtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceIsSelectCapable) {
            let selectable = Unmanaged<CFBoolean>.fromOpaque(selectablePtr).takeUnretainedValue()
            selectableStr = CFBooleanGetValue(selectable) ? " [selectable]" : ""
        }

        print("\(id)\(selectableStr)")
    }
}

func switchInputSource(to targetID: String) -> Bool {
    guard let sources = TISCreateInputSourceList(nil, false)?.takeRetainedValue() as? [TISInputSource] else { return false }
    for source in sources {
        guard let idPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { continue }
        let id = Unmanaged<CFString>.fromOpaque(idPtr).takeUnretainedValue() as String
        if id == targetID {
            let status = TISSelectInputSource(source)
            return status == noErr
        }
    }
    return false
}

let args = CommandLine.arguments

if args.count > 1 {
    if args[1] == "list" {
        listInputSources()
    } else {
        let target = args[1]
        if switchInputSource(to: target) {
            print("Switched to: \(target)")
        } else {
            fputs("Error: failed to switch to '\(target)'\n", stderr)
            exit(1)
        }
    }
} else {
    if let current = getCurrentInputSource() {
        print(current)
    } else {
        fputs("Error: failed to get current input source\n", stderr)
        exit(1)
    }
}
