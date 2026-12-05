/* CONE: Generating a cone. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

int main()
{ FILE *fp;
  int n, i;
  float diam, r, h, delta, alpha, x, y, pi;
  char str[50];
  pi = 4.0 * atan(1.0);
  printf("Diameter of base circle? "); scanf("%f", &diam);
  r = diam/2;
  printf("Altitude? "); scanf("%f", &h);
  printf("Number of polygon edges? ");
  scanf("%d", &n);
  printf("Name of output file? "); scanf("%s", str);
  delta = 2*pi/n;
  fp = fopen(str, "w");
  if (fp == NULL) {printf("File problem"); exit(1);}
  for (i=1; i <= n; i++)
  { alpha = i * delta;
    x = r * cos(alpha); y = r * sin(alpha);
    fprintf(fp, "%2d %f %f %f\n", i, x, y, 0.0);
  }
  fprintf(fp, "%2d %f %f %f\n", n+1, 0.0, 0.0, h);
  fprintf(fp, "Faces:\n");
  for (i=n; i>=1; i--) fprintf(fp, "%3d%s", i,
    (i==1 ? ".\n" : (i%10 == 1 ? "\n" : "")));
  for (i=1; i<=n; i++)
    fprintf(fp, "%2d %2d %2d.\n",
      i, (i == n ? 1 : i+1), n+1);
  fclose(fp);
  return 0;
}
