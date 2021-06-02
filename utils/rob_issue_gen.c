#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

void printfBin(int num, FILE*fp);

int main(int argc, char** argv)
{
    int total_num;
    int LOG2DCLOFFSET;

    int select_num;
    int LOG2REGOFFSET;

    if(argc > 1)
    {
        total_num = atoi(argv[1]);
    }
    else
    {
        total_num = 4; // default
        printf("no total entry num input, default to 4\n");
    }
    if(argc > 2)
    {
        select_num = atoi(argv[2]);
    }
    else
    {
        select_num = 2; // default
        printf("no select entry num input, default to 2\n");
    }
    LOG2DCLOFFSET = log10(total_num/8) / log10(2);
    LOG2REGOFFSET = log10(select_num/8) / log10(2);

    FILE *fp;
    
    if((fp = fopen("rob_issue_gen.txt", "wb+")) == NULL)
    {
        printf("generate file0 open failed\n");
    }


    fprintf(fp, "always_comb begin : issue_valid_reordered_select_comb\n");
    fprintf(fp, "    unique case(issue_valid_reordered)\n");

    char L[100];
    char L2[100];
    int j_num_load;
    for(int i = 0; i < pow(2, total_num); i++) // 2**4
    {
        fprintf(fp, "        %d'b", total_num);
        printfBin(i, fp);
        fprintf(fp, ": begin\n", total_num, i);
        int valid_num[select_num];
        int valid_num_count = 0;
        for(int j = 0; j < select_num; j++) valid_num[j] = 0;
        for(int j = 0; j < total_num; j++)
        {
            if( (i >> j) & 1)
            {
                valid_num[valid_num_count] = j;
                ++valid_num_count;
            }
            if(valid_num_count == select_num) break;
        }
        
        for(int j = 0; j < select_num; j++)
        {
            if(j<valid_num_count) // valid entry
            {
                fprintf(fp, "            issue_valid_comb[%d] = 1;\n", j);
                fprintf(fp, "            issue_index[%d]      = oldest_ptr_plusn[%d];\n", j, valid_num[j]);
            }
            else
            {
                fprintf(fp, "            issue_valid_comb[%d] = 0;\n", j);
            }
        }
        fprintf(fp, "        end\n");
    }
    fprintf(fp, "        default: begin\n");
    for(int j = 0; j < select_num; j++)
    {
        fprintf(fp, "            issue_valid_comb[%d] = 0;\n", j);
    }
    fprintf(fp, "        end\n");
    fprintf(fp, "    endcase\n");
    fprintf(fp, "end\n");
    fclose(fp);

    return 0;
}

void printfBin(int num, FILE*fp)
{
    int temp = num/2;
    if(temp != 0)
    {
        printfBin(temp, fp);
    }
    temp = num%2;
    fprintf(fp, "%d", temp);
}