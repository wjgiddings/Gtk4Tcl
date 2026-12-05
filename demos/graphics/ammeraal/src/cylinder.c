/* CYLINDER: Program to generate a cylinder */
#include <stdio.h>
#include <math.h>
#include <ctype.h>
#include <stdlib.h>

int main()
{ FILE *fp;
  char ch, str[50];
  float diam, r, h, delta, alpha, pi, rcos, rsin, half;
  int i, i1, n;
  pi = 4*atan(1.0);
  do
  { printf("Direction of axis? (X/Y/Z) ");
    ch = getchar(); ch = toupper(ch);
  } while (ch != 'X' && ch != 'Y' && ch != 'Z');
  printf("Diameter? "); scanf("%f", &diam); r = diam/2;
  printf("Altitude? "); scanf("%f", &h); half = h/2;
  printf("Number of polygon edges? "); scanf("%d", &n);
  printf("Name of output file? "); scanf("%s", str);
  fp = fopen(str, "w");
  if (fp == NULL) {printf("File problem"); exit(1);}
  delta = 2 * pi / n;
  for (i=1; i<=n; i++)
  { alpha = i * delta;
    rcos = r * cos(alpha); rsin = r * sin(alpha);
    if (ch == 'Z')
    { fprintf(fp, "%d %f %f %f\n", i, rcos, rsin, half);
      fprintf(fp, "%d %f %f %f\n", i+n, rcos, rsin, -half);
    } else
    if (ch == 'X')
    { fprintf(fp, "%d %f %f %f\n", i, half, rcos, rsin);
      fprintf(fp, "%d %f %f %f\n", i+n, -half, rcos, rsin);
    } else /* ch == 'Y' */
    { fprintf(fp, "%d %f %f %f\n", i, rsin, half, rcos);
      fprintf(fp, "%d %f %f %f\n", i+n, rsin, -half, rcos);
    }
  }
  fprintf(fp, "Faces:\n");
  for (i=1; i<=n; i++)
    fprintf(fp, "%d%s", i,
      i == n ? ".\n" : i%10 ? " " : "\n");
  for (i=1; i<=n; i++)
    fprintf(fp, "%d%s", 2*n+1-i,
      i == n ? ".\n" : i%10 ? " " : "\n");
  for (i=1; i<=n; i++)
  { i1 = i==n ? 1 : i+1;
    fprintf(fp, "%d %d %d %d.\n", i, i+n, i1+n, i1);
  }
  fclose(fp);
  return 0;
}
