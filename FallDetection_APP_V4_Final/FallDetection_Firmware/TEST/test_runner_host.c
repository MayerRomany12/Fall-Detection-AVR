#include <stdio.h>
#include "AVR_Test_Runner.h"
int main(void){unsigned i;Tests_Run();for(i=0;i<tests_total;i++)printf("%u,%u\n",i+1,test_results[i]);printf("total=%u passed=%u failed=%u first_failure=%u line=%u\n",tests_total,tests_passed,tests_failed,failed_test_id,failed_check_line);printf("startup_data_ok=%u initial_total=%u\n",tests_startup_data_ok,tests_initial_total);return tests_failed!=0||!tests_startup_data_ok;}
