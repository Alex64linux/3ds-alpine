#include <fcntl.h>
#include <signal.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <sys/ioctl.h>
#include <linux/input.h>
#include <linux/uinput.h>

static const char *groups[] = {
	"abcdefghijklmnopqrstuvwxyz", "0123456789-./_~",
	"|>&;:*?$'\"=+,<()[]{}#!@%^`\\", "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
};
static const char *plain = "abcdefghijklmnopqrstuvwxyz1234567890-=[];'`\\,./";
static const char *shifted  = "ABCDEFGHIJKLMNOPQRSTUVWXYZ!@#$%^&*()_+{}:\"~|<>?";
static const int codes[] = {
	KEY_A,KEY_B,KEY_C,KEY_D,KEY_E,KEY_F,KEY_G,KEY_H,KEY_I,KEY_J,KEY_K,KEY_L,KEY_M,
	KEY_N,KEY_O,KEY_P,KEY_Q,KEY_R,KEY_S,KEY_T,KEY_U,KEY_V,KEY_W,KEY_X,KEY_Y,KEY_Z,
	KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,
	KEY_MINUS,KEY_EQUAL,KEY_LEFTBRACE,KEY_RIGHTBRACE,KEY_SEMICOLON,KEY_APOSTROPHE,
	KEY_GRAVE,KEY_BACKSLASH,KEY_COMMA,KEY_DOT,KEY_SLASH
};

static int out, tty;

static void ev(int type, int code, int val)
{
	struct input_event e = {0};
	e.type = type; e.code = code; e.value = val;
	if (write(out, &e, sizeof e) != sizeof e) perror("write");
}

static void press(int code, int mod)
{
	if (mod) ev(EV_KEY, mod, 1);
	ev(EV_KEY, code, 1); ev(EV_SYN, SYN_REPORT, 0);
	ev(EV_KEY, code, 0);
	if (mod) ev(EV_KEY, mod, 0);
	ev(EV_SYN, SYN_REPORT, 0);
}

static void wm(int code, int shift)
{
	ev(EV_KEY, KEY_LEFTALT, 1);
	press(code, shift ? KEY_LEFTSHIFT : 0);
	ev(EV_KEY, KEY_LEFTALT, 0);
	ev(EV_SYN, SYN_REPORT, 0);
}

static void show(char c)
{
	char label[] = { '[', ' ', c, ' ', ']', 0 };
	dprintf(tty, "\0337\033[1;44H\033[7m%s\033[0m\0338", label);
	if (getenv("DISPLAY") && fork() == 0) {
		execlp("xsetroot", "xsetroot", "-name", label, (char *)NULL);
		_exit(1);
	}
}

static void type_char(char c)
{
	const char *p = strchr(plain, c);
	if (p) { press(codes[p - plain], 0); return; }
	p = strchr(shifted, c);
	if (p) press(codes[p - shifted], KEY_LEFTSHIFT);
}

static int find_pad(void)
{
	char path[32], name_buf[64];
	for (int i = 0; i < 16; i++) {
		unsigned long bits[KEY_MAX / (8 * sizeof(long)) + 1] = {0};
		snprintf(path, sizeof path, "/dev/input/event%d", i);
		int fd = open(path, O_RDONLY);
		if (fd < 0) continue;
		ioctl(fd, EVIOCGNAME(sizeof name_buf), name_buf);
		if (ioctl(fd, EVIOCGBIT(EV_KEY, sizeof bits), bits) >= 0 &&
		    (bits[BTN_A / (8 * sizeof(long))] >> (BTN_A % (8 * sizeof(long))) & 1))
			return fd;
		close(fd);
	}
	return -1;
}

int main(void)
{
	int in = find_pad(), g = 0, i = 0, sel = 0;
	signal(SIGCHLD, SIG_IGN);
	out = open("/dev/uinput", O_WRONLY);
	tty = open("/dev/tty1", O_WRONLY | O_NOCTTY);
	if (in < 0 || out < 0 || tty < 0 || ioctl(in, EVIOCGRAB, 1) < 0) {
		perror("keyboard3ds"); return 1;
	}
	ioctl(out, UI_SET_EVBIT, EV_KEY);
	for (int k = 1; k < 128; k++) ioctl(out, UI_SET_KEYBIT, k);
	struct uinput_setup us = { .id = { .bustype = BUS_VIRTUAL }, .name = "keyboard3ds" };
	if (ioctl(out, UI_DEV_SETUP, &us) < 0 || ioctl(out, UI_DEV_CREATE) < 0) {
		perror("uinput"); return 1;
	}

	struct input_event e;
	while (read(in, &e, sizeof e) == sizeof e) {
		if (e.type != EV_KEY) continue;
		if (e.code == BTN_SELECT) { sel = e.value != 0; continue; }
		if (e.value != 1) continue;
		int n = strlen(groups[g]);
		switch (e.code) {
		case KEY_UP:    if (sel) press(KEY_UP, 0);    else i = (i + 1) % n; break;
		case KEY_DOWN:  if (sel) press(KEY_DOWN, 0);  else i = (i + n - 1) % n; break;
		case KEY_RIGHT: if (sel) press(KEY_RIGHT, 0); else i = (i + 5) % n; break;
		case KEY_LEFT:  if (sel) press(KEY_LEFT, 0);  else i = (i + n - 5) % n; break;
		case BTN_A:     type_char(groups[g][i]); break;
		case BTN_B:     if (sel) press(KEY_C, KEY_LEFTCTRL); else press(KEY_BACKSPACE, 0); break;
		case BTN_X:     if (sel) wm(KEY_ENTER, 1); else press(KEY_TAB, 0); break;
		case BTN_Y:     if (sel) wm(KEY_Q, 1); else press(KEY_SPACE, 0); break;
		case BTN_START: if (sel) wm(KEY_C, 1); else press(KEY_ENTER, 0); break;
		case BTN_TR:    if (sel) wm(KEY_J, 0); else { g = (g + 1) % 4; i = 0; } break;
		case BTN_TL:    if (sel) wm(KEY_K, 0); else { g = (g + 3) % 4; i = 0; } break;
		}
		show(groups[g][i]);
	}
	return 0;
}
