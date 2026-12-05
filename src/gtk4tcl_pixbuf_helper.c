/* gtk4tcl_pixbuf_helper.c - High-performance pixel processing and skew detection helpers */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

/* --- 1. Deskew / Hough Transform Implementation --- */

typedef struct {
    int m_count;
    int m_index;
    double m_alpha;
    double m_d;
} HoughLine;

typedef struct {
    int m_width;
    int m_height;
    int m_stride;
    int m_channels;
    char *m_buf;
    int m_cDMin;
    double m_cAlphaStart;
    double m_cAlphaStep;
    int m_cSteps;
    double m_cDStep;
    int *m_cHMatrix;
    int m_cHMatrixSize;
} Deskew;

static void Deskew_Init(Deskew *d, char *buf, int width, int height, int stride, int channels) {
    d->m_width = width;
    d->m_height = height;
    d->m_stride = stride;
    d->m_channels = channels;
    d->m_buf = buf;
    d->m_cAlphaStart = -20.0;
    d->m_cAlphaStep = 0.2;
    d->m_cSteps = 40 * 5; // 200 steps
    d->m_cDStep = 1.0;
    d->m_cDMin = -width;
    
    int cDCount = 2 * (width + height) / d->m_cDStep;
    d->m_cHMatrixSize = cDCount * d->m_cSteps;
    d->m_cHMatrix = (int *) calloc(d->m_cHMatrixSize, sizeof(int));
}

static void Deskew_Free(Deskew *d) {
    if (d->m_cHMatrix) {
        free(d->m_cHMatrix);
        d->m_cHMatrix = NULL;
    }
}

static int Deskew_IsBlack(Deskew *d, int x, int y, int stride, int channels) {
    unsigned char *p = (unsigned char *)(d->m_buf + y * stride + x * channels);
    double gray = 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2];
    return (gray < 140);
}

static double Deskew_GetAlpha(Deskew *d, int index) {
    return d->m_cAlphaStart + index * d->m_cAlphaStep;
}

static int Deskew_CalcDIndex(Deskew *d, double dist) {
    return (int)(dist - d->m_cDMin);
}

static void Deskew_CalcPoint(Deskew *d, int x, int y) {
    for (int alpha = 0; alpha < d->m_cSteps; alpha++) {
        double rads = Deskew_GetAlpha(d, alpha) * 3.14159265354 / 180.0;
        double dist = y * cos(rads) - x * sin(rads);
        int dIndex = Deskew_CalcDIndex(d, dist);
        int index = dIndex * d->m_cSteps + alpha;
        d->m_cHMatrix[index]++;
    }
}

static void Deskew_Calc(Deskew *d) {
    int hMin = d->m_height / 4;
    int hMax = d->m_height * 3 / 4;
    for (int y = hMin; y <= hMax; y++) {
        for (int x = 1; x < d->m_width - 1; x++) {
            if (Deskew_IsBlack(d, x, y, d->m_stride, d->m_channels)) {
                if (!Deskew_IsBlack(d, x, y + 1, d->m_stride, d->m_channels)) {
                    Deskew_CalcPoint(d, x, y);
                }
            }
        }
    }
}

static HoughLine **Deskew_GetTop(Deskew *d, int count) {
    HoughLine **hl = (HoughLine **) malloc(count * sizeof(HoughLine *));
    for (int i = 0; i < count; i++) {
        hl[i] = (HoughLine *) calloc(1, sizeof(HoughLine));
    }

    for (int i = 0; i < d->m_cHMatrixSize; i++) {
        if (d->m_cHMatrix[i] > hl[count - 1]->m_count) {
            hl[count - 1]->m_count = d->m_cHMatrix[i];
            hl[count - 1]->m_index = i;
            
            int j = count - 1;
            while (j > 0 && hl[j]->m_count > hl[j - 1]->m_count) {
                HoughLine *tmp = hl[j];
                hl[j] = hl[j - 1];
                hl[j - 1] = tmp;
                j--;
            }
        }
    }

    for (int i = 0; i < count; i++) {
        int dIndex = hl[i]->m_index / d->m_cSteps;
        int alphaIndex = hl[i]->m_index - dIndex * d->m_cSteps;
        hl[i]->m_alpha = Deskew_GetAlpha(d, alphaIndex);
        hl[i]->m_d = dIndex + d->m_cDMin;
    }

    return hl;
}

static double Deskew_GetSkewAngle(Deskew *d) {
    int count = 20;
    double sum = 0.0;
    
    Deskew_Calc(d);
    
    HoughLine **top = Deskew_GetTop(d, count);
    if (!top) return 0.0;

    for (int i = 0; i < count; i++) {
        sum += top[i]->m_alpha;
        free(top[i]);
    }
    free(top);
    
    return sum / count;
}

__attribute__((visibility("default")))
double get_skew_angle(char *pixels, int width, int height, int stride, int channels) {
    Deskew d;
    Deskew_Init(&d, pixels, width, height, stride, channels);
    double angle = Deskew_GetSkewAngle(&d);
    Deskew_Free(&d);
    return angle;
}

/* --- 2. Optimized Image Filters --- */

__attribute__((visibility("default")))
void gcl_filter_invert(char *pixels, int width, int height, int stride, int channels) {
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            p[0] = 255 - p[0];
            p[1] = 255 - p[1];
            p[2] = 255 - p[2];
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_grayscale(char *pixels, int width, int height, int stride, int channels) {
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            unsigned char gray = (unsigned char)(0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]);
            p[0] = gray;
            p[1] = gray;
            p[2] = gray;
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_brightness(char *pixels, int width, int height, int stride, int channels, double val) {
    int offset = (int)val;
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            for (int c = 0; c < 3; c++) {
                int v = p[c] + offset;
                p[c] = (v < 0) ? 0 : ((v > 255) ? 255 : v);
            }
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_contrast(char *pixels, int width, int height, int stride, int channels, double val) {
    if (val > 1.0) val = 1.0;
    if (val < -1.0) val = -1.0;
    val = val * 0.25;

    unsigned char bmin = 255;
    unsigned char bmax = 0;
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            unsigned char gray = (unsigned char)(0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]);
            if (gray < bmin) bmin = gray;
            if (gray > bmax) bmax = gray;
        }
    }
    double mid = (bmin + bmax) / 2.0;

    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            double gray = 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2];
            int r = p[0];
            int g = p[1];
            int b = p[2];
            if (gray > mid) {
                r += (int)(r * val);
                g += (int)(g * val);
                b += (int)(b * val);
            } else {
                r -= (int)(r * val);
                g -= (int)(g * val);
                b -= (int)(b * val);
            }
            p[0] = (r < 0) ? 0 : ((r > 255) ? 255 : r);
            p[1] = (g < 0) ? 0 : ((g > 255) ? 255 : g);
            p[2] = (b < 0) ? 0 : ((b > 255) ? 255 : b);
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_gamma(char *pixels, int width, int height, int stride, int channels, double val) {
    unsigned char lut[256];
    double exponent = 1.0 / val;
    for (int i = 0; i < 256; i++) {
        lut[i] = (unsigned char)(pow(i / 255.0, exponent) * 255.0 + 0.5);
    }
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            p[0] = lut[p[0]];
            p[1] = lut[p[1]];
            p[2] = lut[p[2]];
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_posterize(char *pixels, int width, int height, int stride, int channels, int steps) {
    if (steps < 2) steps = 2;
    if (steps > 85) steps = 85;
    
    unsigned char lut[256];
    double dy = 256.0 / steps - 2.0;
    
    double ix = 0.0;
    double oy = 0.0;
    double jj = 0.0;
    
    do {
        if ((int)ix == (int)(jj + dy)) {
            oy += dy;
            jj += dy;
        }
        lut[(int)ix] = (unsigned char)oy;
        if ((int)ix == 255) {
            lut[255] = 255;
        }
        ix += 1.0;
    } while (ix < 256.0);
    
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            p[0] = lut[p[0]];
            p[1] = lut[p[1]];
            p[2] = lut[p[2]];
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_colorize(char *pixels, int width, int height, int stride, int channels, double r_offset, double g_offset, double b_offset) {
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            int r = p[0] + (int)r_offset;
            int g = p[1] + (int)g_offset;
            int b = p[2] + (int)b_offset;
            p[0] = (r < 0) ? 0 : ((r > 255) ? 255 : r);
            p[1] = (g < 0) ? 0 : ((g > 255) ? 255 : g);
            p[2] = (b < 0) ? 0 : ((b > 255) ? 255 : b);
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_saturation(char *pixels, int width, int height, int stride, int channels, double val) {
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            unsigned char gray = (unsigned char)(0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]);
            for (int c = 0; c < 3; c++) {
                int v = (int)(gray + val * (p[c] - gray));
                p[c] = (v < 0) ? 0 : ((v > 255) ? 255 : v);
            }
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_emboss(char *pixels, int width, int height, int stride, int channels, double dx_val, double dy_val) {
    int dx = (int)dx_val;
    int dy = (int)dy_val;
    
    unsigned char *temp = (unsigned char *) malloc(height * stride);
    if (!temp) return;
    memcpy(temp, pixels, height * stride);
    
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            
            int nx = x + dy;
            int ny = y + dx;
            
            if (nx < 0) nx = 0;
            if (nx >= width) nx = width - 1;
            if (ny < 0) ny = 0;
            if (ny >= height) ny = height - 1;
            
            unsigned char *upleft = temp + ny * stride + nx * channels;
            
            int diff_r = p[0] - upleft[0];
            int diff_g = p[1] - upleft[1];
            int diff_b = p[2] - upleft[2];
            
            int maxDiff = 0;
            if ((abs(diff_r) == diff_g && diff_g > diff_b) || (abs(diff_r) == diff_b && diff_b > diff_g)) {
                maxDiff = diff_r;
            } else {
                int max_gb = (diff_g > diff_b) ? diff_g : diff_b;
                maxDiff = (diff_r > max_gb) ? diff_r : max_gb;
            }
            
            int v = 128 + maxDiff;
            if (v < 0) v = 0;
            if (v > 255) v = 255;
            
            p[0] = v;
            p[1] = v;
            p[2] = v;
        }
    }
    free(temp);
}

__attribute__((visibility("default")))
void gcl_filter_pixelate(char *pixels, int width, int height, int stride, int channels, double dx_val, double dy_val) {
    int dx = (int)dx_val;
    int dy = (int)dy_val;
    if (dx < 1) dx = 1;
    if (dy < 1) dy = 1;
    
    for (int by = 0; by < height; by += dy) {
        for (int bx = 0; bx < width; bx += dx) {
            unsigned char r = 0, g = 0, b = 0, a = 255;
            unsigned char *src = (unsigned char *)(pixels + by * stride + bx * channels);
            r = src[0];
            g = src[1];
            b = src[2];
            if (channels == 4) a = src[3];
            
            for (int y = by; y < by + dy && y < height; y++) {
                unsigned char *row = (unsigned char *)(pixels + y * stride);
                for (int x = bx; x < bx + dx && x < width; x++) {
                    unsigned char *p = row + x * channels;
                    p[0] = r;
                    p[1] = g;
                    p[2] = b;
                    if (channels == 4) p[3] = a;
                }
            }
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_convolve3x3(char *pixels, int width, int height, int stride, int channels, float *kernel, float divisor, float offset) {
    unsigned char *temp = (unsigned char *) malloc(height * stride);
    if (!temp) return;
    memcpy(temp, pixels, height * stride);

    for (int y = 1; y < height - 1; y++) {
        unsigned char *dest_row = temp + y * stride;
        for (int x = 1; x < width - 1; x++) {
            unsigned char *dest = dest_row + x * channels;
            for (int c = 0; c < 3; c++) {
                float sum = 0.0f;
                for (int ky = -1; ky <= 1; ky++) {
                    unsigned char *src_row = (unsigned char *)(pixels + (y + ky) * stride);
                    for (int kx = -1; kx <= 1; kx++) {
                        unsigned char val = src_row[(x + kx) * channels + c];
                        sum += val * kernel[(ky + 1) * 3 + (kx + 1)];
                    }
                }
                int v = (int)(sum / divisor + offset);
                dest[c] = (v < 0) ? 0 : ((v > 255) ? 255 : v);
            }
        }
    }
    memcpy(pixels, temp, height * stride);
    free(temp);
}

__attribute__((visibility("default")))
void gcl_filter_sepia(char *pixels, int width, int height, int stride, int channels) {
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            int r = (int)(0.393 * p[0] + 0.769 * p[1] + 0.189 * p[2]);
            int g = (int)(0.349 * p[0] + 0.686 * p[1] + 0.168 * p[2]);
            int b = (int)(0.272 * p[0] + 0.534 * p[1] + 0.131 * p[2]);
            p[0] = (r > 255) ? 255 : r;
            p[1] = (g > 255) ? 255 : g;
            p[2] = (b > 255) ? 255 : b;
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_vignette(char *pixels, int width, int height, int stride, int channels, double radius, double intensity) {
    double cx = width / 2.0;
    double cy = height / 2.0;
    double max_dist = sqrt(cx * cx + cy * cy) * radius;
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            double dx = x - cx;
            double dy = y - cy;
            double dist = sqrt(dx * dx + dy * dy);
            if (dist > max_dist) {
                double factor = 1.0 - ((dist - max_dist) / (max_dist)) * intensity;
                if (factor < 0.0) factor = 0.0;
                p[0] = (unsigned char)(p[0] * factor);
                p[1] = (unsigned char)(p[1] * factor);
                p[2] = (unsigned char)(p[2] * factor);
            }
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_threshold(char *pixels, int width, int height, int stride, int channels, double val) {
    int threshold = (int)val;
    for (int y = 0; y < height; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < width; x++) {
            unsigned char *p = row + x * channels;
            unsigned char gray = (unsigned char)(0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]);
            unsigned char color_val = (gray >= threshold) ? 255 : 0;
            p[0] = color_val;
            p[1] = color_val;
            p[2] = color_val;
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_sobel(char *pixels, int width, int height, int stride, int channels) {
    unsigned char *temp = (unsigned char *) malloc(height * stride);
    if (!temp) return;
    memcpy(temp, pixels, height * stride);

    for (int y = 1; y < height - 1; y++) {
        unsigned char *dest_row = temp + y * stride;
        for (int x = 1; x < width - 1; x++) {
            unsigned char *dest = dest_row + x * channels;
            
            int gx_r = 0, gx_g = 0, gx_b = 0;
            int gy_r = 0, gy_g = 0, gy_b = 0;
            
            for (int ky = -1; ky <= 1; ky++) {
                unsigned char *src_row = (unsigned char *)(pixels + (y + ky) * stride);
                for (int kx = -1; kx <= 1; kx++) {
                    unsigned char *p = src_row + (x + kx) * channels;
                    int factor_x = kx * (abs(ky) == 1 ? 1 : 2);
                    int factor_y = ky * (abs(kx) == 1 ? 1 : 2);
                    
                    gx_r += p[0] * factor_x;
                    gx_g += p[1] * factor_x;
                    gx_b += p[2] * factor_x;
                    
                    gy_r += p[0] * factor_y;
                    gy_g += p[1] * factor_y;
                    gy_b += p[2] * factor_y;
                }
            }
            
            int val_r = (int)sqrt(gx_r * gx_r + gy_r * gy_r);
            int val_g = (int)sqrt(gx_g * gx_g + gy_g * gy_g);
            int val_b = (int)sqrt(gx_b * gx_b + gy_b * gy_b);
            
            dest[0] = (val_r > 255) ? 255 : val_r;
            dest[1] = (val_g > 255) ? 255 : val_g;
            dest[2] = (val_b > 255) ? 255 : val_b;
        }
    }
    memcpy(pixels, temp, height * stride);
    free(temp);
}

__attribute__((visibility("default")))
void gcl_filter_blend(char *dest_pixels, int w, int h, int dest_stride, int dest_channels,
                      char *src_pixels, int src_stride, int src_channels,
                      double alpha,
                      char *mask_pixels, int mask_stride, int mask_channels) {
    for (int y = 0; y < h; y++) {
        unsigned char *p_dest = (unsigned char *)(dest_pixels + y * dest_stride);
        unsigned char *p_src = (unsigned char *)(src_pixels + y * src_stride);
        unsigned char *p_mask = mask_pixels ? (unsigned char *)(mask_pixels + y * mask_stride) : NULL;
        
        for (int x = 0; x < w; x++) {
            unsigned char *d = p_dest + x * dest_channels;
            unsigned char *s = p_src + x * src_channels;
            
            double eff_alpha = alpha;
            if (p_mask) {
                unsigned char *m = p_mask + x * mask_channels;
                double mask_lum = (0.299 * m[0] + 0.587 * m[1] + 0.114 * m[2]) / 255.0;
                eff_alpha *= mask_lum;
            }
            
            if (eff_alpha < 0.0) eff_alpha = 0.0;
            if (eff_alpha > 1.0) eff_alpha = 1.0;
            
            d[0] = (unsigned char)((1.0 - eff_alpha) * d[0] + eff_alpha * s[0]);
            d[1] = (unsigned char)((1.0 - eff_alpha) * d[1] + eff_alpha * s[1]);
            d[2] = (unsigned char)((1.0 - eff_alpha) * d[2] + eff_alpha * s[2]);
        }
    }
}

__attribute__((visibility("default")))
void gcl_draw_histogram(char *src_pixels, int w, int h, int stride, int channels,
                         char *dest_pixels, int dest_w, int dest_h, int dest_stride, int dest_channels) {
    unsigned int r_hist[256] = {0};
    unsigned int g_hist[256] = {0};
    unsigned int b_hist[256] = {0};
    
    for (int y = 0; y < h; y++) {
        unsigned char *row = (unsigned char *)(src_pixels + y * stride);
        for (int x = 0; x < w; x++) {
            unsigned char *p = row + x * channels;
            r_hist[p[0]]++;
            g_hist[p[1]]++;
            b_hist[p[2]]++;
        }
    }
    
    unsigned int max_val = 0;
    for (int i = 0; i < 256; i++) {
        if (r_hist[i] > max_val) max_val = r_hist[i];
        if (g_hist[i] > max_val) max_val = g_hist[i];
        if (b_hist[i] > max_val) max_val = b_hist[i];
    }
    if (max_val == 0) max_val = 1;
    
    for (int y = 0; y < dest_h; y++) {
        unsigned char *row = (unsigned char *)(dest_pixels + y * dest_stride);
        for (int x = 0; x < dest_w; x++) {
            unsigned char *p = row + x * dest_channels;
            p[0] = 30;
            p[1] = 30;
            p[2] = 35;
            if (dest_channels == 4) p[3] = 255;
        }
    }
    
    for (int i = 0; i < 256; i++) {
        int x = (i * dest_w) / 256;
        int next_x = ((i + 1) * dest_w) / 256;
        if (next_x <= x) next_x = x + 1;
        if (next_x > dest_w) next_x = dest_w;
        
        int r_h = (r_hist[i] * (dest_h - 10)) / max_val;
        int g_h = (g_hist[i] * (dest_h - 10)) / max_val;
        int b_h = (b_hist[i] * (dest_h - 10)) / max_val;
        
        for (int bx = x; bx < next_x; bx++) {
            for (int by = dest_h - 1; by >= dest_h - r_h; by--) {
                unsigned char *p = (unsigned char *)(dest_pixels + by * dest_stride + bx * dest_channels);
                int val = p[0] + 120;
                p[0] = val > 255 ? 255 : val;
            }
            for (int by = dest_h - 1; by >= dest_h - g_h; by--) {
                unsigned char *p = (unsigned char *)(dest_pixels + by * dest_stride + bx * dest_channels);
                int val = p[1] + 120;
                p[1] = val > 255 ? 255 : val;
            }
            for (int by = dest_h - 1; by >= dest_h - b_h; by--) {
                unsigned char *p = (unsigned char *)(dest_pixels + by * dest_stride + bx * dest_channels);
                int val = p[2] + 120;
                p[2] = val > 255 ? 255 : val;
            }
        }
    }
}

__attribute__((visibility("default")))
void gcl_filter_enhance(char *pixels, int w, int h, int stride, int channels) {
    unsigned char min_r = 255, max_r = 0;
    unsigned char min_g = 255, max_g = 0;
    unsigned char min_b = 255, max_b = 0;
    
    for (int y = 0; y < h; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < w; x++) {
            unsigned char *p = row + x * channels;
            if (p[0] < min_r) min_r = p[0];
            if (p[0] > max_r) max_r = p[0];
            if (p[1] < min_g) min_g = p[1];
            if (p[1] > max_g) max_g = p[1];
            if (p[2] < min_b) min_b = p[2];
            if (p[2] > max_b) max_b = p[2];
        }
    }
    
    int range_r = max_r - min_r; if (range_r == 0) range_r = 1;
    int range_g = max_g - min_g; if (range_g == 0) range_g = 1;
    int range_b = max_b - min_b; if (range_b == 0) range_b = 1;
    
    for (int y = 0; y < h; y++) {
        unsigned char *row = (unsigned char *)(pixels + y * stride);
        for (int x = 0; x < w; x++) {
            unsigned char *p = row + x * channels;
            int r = ((p[0] - min_r) * 255) / range_r;
            int g = ((p[1] - min_g) * 255) / range_g;
            int b = ((p[2] - min_b) * 255) / range_b;
            int lum = (int)(0.299 * r + 0.587 * g + 0.114 * b);
            int new_r = (int)(lum + 1.15 * (r - lum));
            int new_g = (int)(lum + 1.15 * (g - lum));
            int new_b = (int)(lum + 1.15 * (b - lum));
            p[0] = new_r < 0 ? 0 : (new_r > 255 ? 255 : new_r);
            p[1] = new_g < 0 ? 0 : (new_g > 255 ? 255 : new_g);
            p[2] = new_b < 0 ? 0 : (new_b > 255 ? 255 : new_b);
        }
    }
}
