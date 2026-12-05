/* GENROTA: A general program to rotate a set of points.
   After compilation it is to be linked together with the
   module TRAFO.OBJ.
*/
#include <stdio.h>
#include <math.h>
#include <stdlib.h>

void initrotate(double xA, double yA, double zA,
                double v1, double v2, double v3, double alpha);
void rotate(double x, double y, double z,
            double *px1, double *py1, double *pz1);

int main()
{ FILE *fp1, *fp2;
  double xA, yA, zA, v1, v2, v3, alphadeg, alpha,
         x, y, z, x1, y1, z1, pi;
  char str[30];
  int nr, ch, n=0;
  printf("Input file: "); scanf("%s", str);
  fp1 = fopen(str, "r");
  printf("Output file: "); scanf("%s", str);
  fp2 = fopen(str, "w");
  if (fp1 == NULL || fp2 == NULL)
  { printf("File problem\n"); exit(1);
  }
  printf("Enter xA, yA, zA: ");
  scanf("%lf %lf %lf", &xA, &yA, &zA);
  printf("Enter v1, v2, v3: ");
  scanf("%lf %lf %lf", &v1, &v2, &v3);
  printf("Enter alpha (in degrees): ");
  scanf("%lf", &alphadeg);
  pi = 4 * atan(1.0);
  alpha = alphadeg * pi/180; /* alpha in radians */
  initrotate(xA, yA, zA, v1, v2, v3, alpha);
  while (fscanf(fp1, "%d %lf %lf %lf", &nr, &x, &y, &z) == 4)
  { rotate(x, y, z, &x1, &y1, &z1);
    n++;
    fprintf(fp2, "%d %f %f %f\n", nr, x1, y1, z1);
  }
  while ((ch = getc(fp1)) != EOF) putc(ch, fp2);
  fclose(fp1); fclose(fp2);
  printf("Ready! %d points rotated\n", n);
  return 0;
}
