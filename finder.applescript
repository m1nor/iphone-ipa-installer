on open selectedFiles
    set appDirectory to POSIX path of (path to me)
    set installerPath to appDirectory & "Contents/Resources/iphone-ipa-installer"
    set sessionRoot to (do shell script "printf %s \"$HOME\"") & "/Library/Logs/iPhone IPA Installer/Finder"

    set sessionDirectory to do shell script "umask 077; /bin/mkdir -p " & quoted form of sessionRoot & " && /usr/bin/mktemp -d " & quoted form of (sessionRoot & "/open-XXXXXX")
    set receiptPath to sessionDirectory & "/exit-code.txt"
    set commandText to "ipa_install_result=0" & linefeed
    repeat with selectedFile in selectedFiles
        set commandText to commandText & "/bin/bash " & quoted form of installerPath & " -- " & quoted form of (POSIX path of selectedFile) & " || ipa_install_result=$?" & linefeed
    end repeat
    set commandText to commandText & "printf '%s\\n' \"$ipa_install_result\" > " & quoted form of (receiptPath & ".next") & "; /bin/mv " & quoted form of (receiptPath & ".next") & " " & quoted form of receiptPath
    tell application id "com.apple.Terminal"
        set installationTab to do script commandText
        set installationTTY to tty of installationTab
        set installationWindowID to 0
        repeat with candidateWindow in windows
            repeat with candidateTab in tabs of candidateWindow
                if tty of candidateTab is installationTTY then set installationWindowID to id of candidateWindow
            end repeat
        end repeat
        activate
    end tell
    do shell script "printf '%s\\n' " & quoted form of (installationWindowID as text) & " > " & quoted form of (sessionDirectory & "/window-id.txt")
    repeat
        set receiptReady to do shell script "if /bin/test -f " & quoted form of receiptPath & "; then printf ready; fi"
        if receiptReady is "ready" then
            set exitCode to (read (POSIX file receiptPath)) as integer
            exit repeat
        end if
        tell application id "com.apple.Terminal"
            if not (exists window id installationWindowID) then return
        end tell
        delay 0.5
    end repeat
    if exitCode is not 0 then return
    tell application id "com.apple.Terminal"
        if not (exists window id installationWindowID) then return
        repeat while busy of installationTab
            delay 0.1
        end repeat
        if (count of tabs of window id installationWindowID) is 1 then
            close window id installationWindowID
        else
            do script "exit 0" in installationTab
        end if
        if (count of windows) is 0 then quit
    end tell
    do shell script "printf 'success\\n' > " & quoted form of (sessionDirectory & "/completed.txt")
end open
