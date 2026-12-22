# Profile README update from WSL

Why: the GitHub Action stopped working for two reasons. Its token (PROFILE_READER_TOKEN) was rejected with "Bad credentials (HTTP 401)", so it had expired or been revoked. Since then GitHub has also refused to start jobs because the account is locked over billing. The Action is now disabled in the repo's Actions tab, so it can't clash with this job.

## One time setup in WSL (Ubuntu)
1. sudo apt install -y git python3 gh
2. gh auth login   (pick GitHub.com, SSH or HTTPS, sign in in the browser)
3. Copy update-profile-readme.sh to ~/bin/ and run: chmod +x ~/bin/update-profile-readme.sh
4. Test it once: ~/bin/update-profile-readme.sh ; then read ~/.local/state/profile-readme.log
   If you push over HTTPS instead of SSH, run it with REPO_URL=https://github.com/Philinzag/philinzag.git the first time.

## Daily run (cron)
1. Make sure cron runs in WSL: sudo service cron start
   (to start it with WSL, add to /etc/wsl.conf:  [boot]  command = service cron start )
2. crontab -e and add:

   0 7 * * * $HOME/bin/update-profile-readme.sh

It only runs while WSL is up. If the laptop was off, the next run catches up the stats and footer.

## Snake
The Generate Snake Action is still on and fails until billing is sorted. Leave it, or disable it in the Actions tab.
