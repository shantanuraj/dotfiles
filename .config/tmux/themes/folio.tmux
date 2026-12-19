# Folio. tmux 3.8 resolves theme colours per client, including after a mode change.
# Black/white are the status bar and its text; the greys are selection and muted text.
set -s theme detect
set -s light-theme-black      '#EBE5D9'
set -s light-theme-white      '#282723'
set -s light-theme-dark-grey  '#C6D8D5'
set -s light-theme-light-grey '#676157'
set -s light-theme-red        '#A43246'
set -s light-theme-green      '#47613D'
set -s light-theme-yellow     '#984423'
set -s light-theme-blue       '#39617B'
set -s light-theme-magenta    '#7D4D6A'
set -s light-theme-cyan       '#30655E'
set -s dark-theme-black       '#1A160F'
set -s dark-theme-white       '#EAE0D0'
set -s dark-theme-dark-grey   '#384C4B'
set -s dark-theme-light-grey  '#A3988D'
set -s dark-theme-red         '#E78985'
set -s dark-theme-green       '#A6BB8C'
set -s dark-theme-yellow      '#EC9E73'
set -s dark-theme-blue        '#8CB4CA'
set -s dark-theme-magenta     '#CAA0BB'
set -s dark-theme-cyan        '#88BDB0'

set -g status on
set -g status-position bottom
set -g status-justify left
set -g status-left-length 40
set -g status-right-length 120
set -g status-style 'fg=themelightgrey,bg=themeblack'
set -g status-left ''
set -g status-right '#{?client_prefix,#[fg=themeblack#,bg=themeyellow#,bold] prefix #[default] ,}#[fg=themewhite,bold]#S #[fg=themelightgrey,nobold]| %a %b %e %H:%M '

set -g window-status-separator ''
set -g window-status-style 'fg=themelightgrey,bg=themeblack'
set -g window-status-current-style 'fg=themewhite,bg=themedarkgrey,bold'
set -g window-status-activity-style 'fg=themeyellow,bg=themeblack'
set -g window-status-bell-style 'fg=themered,bg=themeblack,bold'
set -g window-status-format ' #I:#{window_name} '
set -g window-status-current-format ' #I:#{window_name}#{?window_zoomed_flag,+,} '

set -g pane-border-status top
set -g pane-border-style 'fg=themelightgrey'
set -g pane-active-border-style 'fg=themeyellow'
set -g pane-border-format ' #{pane_index}: #{pane_current_command} #[fg=themelightgrey](#{b:pane_current_path}) '
set -g message-style 'fg=themewhite,bg=themeblack'
set -g message-command-style 'fg=themeyellow,bg=themeblack'
set -g mode-style 'fg=themewhite,bg=themedarkgrey'
set -g copy-mode-match-style 'fg=themewhite,bg=themedarkgrey'
set -g copy-mode-current-match-style 'fg=themeblack,bg=themeyellow,bold'
set -g popup-style 'fg=themewhite,bg=themeblack'
set -g popup-border-style 'fg=themelightgrey,bg=themeblack'
set -g display-panes-active-colour themeyellow
set -g display-panes-colour themelightgrey
set -g clock-mode-colour themeyellow
