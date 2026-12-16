// Run classic CMatrix in a private terminal. Only Hyprlock receives input.
#include <pty.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/prctl.h>
#include <poll.h>
#include <unistd.h>
#include <vterm.h>

static int rows = 52;
static int cols = 176;

static void glyph(FILE *out, VTermScreenCell cell) {
  unsigned ch = cell.chars[0];
  if (ch <= 32 || ch > 126) {
    fputc(' ', out);
    return;
  }

  int white = VTERM_COLOR_IS_INDEXED(&cell.fg) && cell.fg.indexed.idx == 7;
  if (white) fputs("<span foreground='#ffffff'>", out);
  // Escape Pango markup and Hyprlock variables.
  switch (ch) {
    case '&': fputs("&amp;", out); break;
    case '<': fputs("&lt;", out); break;
    case '>': fputs("&gt;", out); break;
    case '$': fputs("&#36;", out); break;
    default: fputc(ch, out);
  }
  if (white) fputs("</span>", out);
}

static int draw(VTermScreen *screen) {
  FILE *out = fopen("next", "w");
  if (!out) return 1;
  fputs("<span background='#000000'>", out);
  for (int y = 0; y < rows; y++) {
    for (int x = 0; x < cols; x++) {
      VTermScreenCell cell = {0};
      vterm_screen_get_cell(screen, (VTermPos){y, x}, &cell);
      glyph(out, cell);
    }
    if (y + 1 < rows) fputc('\n', out);
  }
  fputs("</span>", out);
  // Publish complete frames only.
  return fclose(out) || rename("next", "frame");
}

int main(int argc, char **argv) {
  if (argc == 3) {
    int width = atoi(argv[1]), height = atoi(argv[2]);
    // Leave a small margin for font metrics and fractional output scales.
    if (width >= 320 && width <= 8192) cols = width / 15 + 3;
    if (height >= 240 && height <= 8192) rows = height / 30 + 2;
  }
  struct winsize size = {rows, cols, 0, 0};
  int fd;
  pid_t child = forkpty(&fd, NULL, NULL, &size);
  if (child < 0) return 1;
  if (!child) {
    prctl(PR_SET_PDEATHSIG, SIGKILL);
    setenv("TERM", "xterm-256color", 1);
    execl("/usr/bin/cmatrix", "cmatrix", NULL);
    _exit(1);
  }

  VTerm *vt = vterm_new(rows, cols);
  VTermScreen *screen = vterm_obtain_screen(vt);
  vterm_screen_enable_altscreen(screen, 1);
  vterm_screen_reset(screen, 1);
  char buf[32768];
  ssize_t n;
  // A single curses refresh spans many writes. Wait for the short gap
  // between frames so the overlay never shows a half-updated terminal.
  struct pollfd input = {fd, POLLIN, 0};
  while (!access("active", F_OK)) {
    do {
      n = read(fd, buf, sizeof buf);
      if (n <= 0) return 1;
      vterm_input_write(vt, buf, n);
    } while (poll(&input, 1, 3) > 0);
    if (draw(screen)) return 1;
  }
  return 0;
}
