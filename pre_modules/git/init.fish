#!/usr/bin/env fish

set DOTFILES_ROOT (pwd -P)
set STEP_PATH $DOTFILES_ROOT/pre_modules/git
source $DOTFILES_ROOT/lib/*

set -l gitconfig $STEP_PATH/.gitconfig

# Fill in the author identity in the repo's .gitconfig only when it is empty,
# so re-runs don't re-ask. The prompt configures the .gitconfig file itself;
# the file is then linked into $HOME below.
if test -z (git config --file $gitconfig --get user.name)
    ask 'What is your github author name?'
    read user_name
    test -n "$user_name"
        or abort "empty author name"
    git config --file $gitconfig user.name "$user_name"
        or abort 'failed to set git author name'
end
if test -z (git config --file $gitconfig --get user.email)
    ask 'What is your github author email?'
    read user_email
    test -n "$user_email"
        or abort "empty author email"
    git config --file $gitconfig user.email "$user_email"
        or abort 'failed to set git author email'
end

lnWithBackup $gitconfig $HOME/.gitconfig
