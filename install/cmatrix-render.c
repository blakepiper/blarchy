// Run classic CMatrix in a private terminal. Only Hyprlock receives input.
#include <pty.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/prctl.h>
#include <time.h>
#include <unistd.h>
#include <vterm.h>

#define ROWS 74
#define COLS 246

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
  for (int y = 0; y < ROWS; y++) {
    for (int x = 0; x < COLS; x++) {
      VTermScreenCell cell = {0};
      vterm_screen_get_cell(screen, (VTermPos){y, x}, &cell);
      glyph(out, cell);
    }
    if (y + 1 < ROWS) fputc('\n', out);
  }
  // Publish complete frames only.
  return fclose(out) || rename("next", "frame");
}

int main(void) {
  struct winsize size = {ROWS, COLS, 0, 0};
  int fd;
  pid_t child = forkpty(&fd, NULL, NULL, &size);
  if (child < 0) return 1;
  if (!child) {
    prctl(PR_SET_PDEATHSIG, SIGKILL);
    setenv("TERM", "xterm-256color", 1);
    execl("/usr/bin/cmatrix", "cmatrix", NULL);
    _exit(1);
  }

  VTerm *vt = vterm_new(ROWS, COLS);
  VTermScreen *screen = vterm_obtain_screen(vt);
  vterm_screen_enable_altscreen(screen, 1);
  vterm_screen_reset(screen, 1);
  char buf[32768];
  ssize_t n;
  long last = 0;
  while ((n = read(fd, buf, sizeof buf)) > 0 && !access("active", F_OK)) {
    vterm_input_write(vt, buf, n);
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    long now = ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
    if (now - last < 90) continue;
    last = now;
    if (draw(screen)) return 1;
  }
  return 0;
}
