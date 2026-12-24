#!/bin/sh

SSID=$1
SITE_SURVEY_TBL=/tmp/sitesurvey.tbl
SITE_SURVEY_TBL_TMP=/tmp/sitesurvey.tbl.swap

#Need 4 times ...


for i in 1 2 3 4
do
	iwpriv apcli0 set SiteSurvey=1
	iwpriv apcli0 get_site_survey | sed '$d' > $SITE_SURVEY_TBL_TMP
			
				
	iwpriv apcli0 set SiteSurvey=1
	iwpriv apcli0 get_site_survey | sed '1,2d$d' >> $SITE_SURVEY_TBL_TMP
							
							
	iwpriv apcli0 set SiteSurvey=1
	iwpriv apcli0 get_site_survey | sed '1,2d$d' >> $SITE_SURVEY_TBL_TMP
									
								
										
	iwpriv apcli0 set SiteSurvey=1
	iwpriv apcli0 get_site_survey | sed '1,2d$d' >> $SITE_SURVEY_TBL_TMP
											
												
	cp $SITE_SURVEY_TBL_TMP $SITE_SURVEY_TBL
	sync;sync
														
#echo $SSID	
															
	if grep -Fq $SSID /tmp/sitesurvey.tbl 
		then
		exit 0
	fi
																					
	sleep 1	
																						
																								
done
																								
