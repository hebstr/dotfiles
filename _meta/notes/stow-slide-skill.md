# Stow the /slide skill

*2026-11-20T11:09:27Z by Showboat 0.6.1*
<!-- showboat-id: 2106b518-44dc-4371-a904-7510370d8d9d -->

Link the new personal skill claude/.claude/skills/slide into ~/.claude/skills so Claude Code loads /slide. The dry run (stow -n -v claude) showed a single LINK and no conflict.

```bash
cd ~/dotfiles && stow -v claude 2>&1 | grep -v "^BUG in find_stowed_path"; echo "exit=${PIPESTATUS[0]}"
```

```output
LINK: .claude/skills/slide => ../../dotfiles/claude/.claude/skills/slide
exit=0
```

```bash
readlink -e ~/.claude/skills/slide/SKILL.md
```

```output
/home/julien/dotfiles/claude/.claude/skills/slide/SKILL.md
```
