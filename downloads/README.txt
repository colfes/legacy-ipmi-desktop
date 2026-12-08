This folder appears inside the container as ~/Downloads.

Both browsers save their downloads here, and ipmi-kvm stores the console
files it fetches. Drop .jnlp files into this folder to open them inside the
container.

.jnlp files from a BMC can contain its address and session credentials.
.gitignore keeps everything in this folder except this file out of Git.
