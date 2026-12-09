#!/usr/bin/env fish

set DOTFILES_ROOT (pwd -P)
set STEP_PATH $DOTFILES_ROOT/pre_modules/git
source $DOTFILES_ROOT/lib/*

# Prompt for a git identity field and write it into the given config file, but
# only when that file does not already have it set (so re-runs don't re-ask).
# $argv: <config-file> <field: user.name|user.email> <host-label> <prompt>
function fill_identity
    set -l file $argv[1]
    set -l field $argv[2]
    set -l host $argv[3]
    set -l prompt $argv[4]

    if test -z (git config --file $file --get $field)
        ask "$host: $prompt"
        read value
        test -n "$value"
            or abort "empty $field for $host"
        git config --file $file $field "$value"
            or abort "failed to set $field for $host"
    end
end

set -l com $STEP_PATH/.gitconfig-com
set -l sap $STEP_PATH/.gitconfig-sap

fill_identity $com user.name  'github.com'       'What is your github author name?'
fill_identity $com user.email 'github.com'       'What is your github author email?'
fill_identity $sap user.name  'github.tools.sap' 'What is your github tools author name?'
fill_identity $sap user.email 'github.tools.sap' 'What is your github tools author email?'

lnWithBackup $STEP_PATH/.gitconfig     $HOME/.gitconfig
lnWithBackup $com                      $HOME/.gitconfig-com
lnWithBackup $sap                      $HOME/.gitconfig-sap
