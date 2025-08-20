/************************************************************************/
/*                                                                      */
/*        Recommendations via Learning to Rank with OML                 */
/*                      Harry Snart, August 2025                        */
/*                                                                      */
/************************************************************************/

/* About this script */

/* This script implements learning to rank via extreme gradient boosting using OML4SQL. */
/* learning to rank seeks to predict a label of a document conditioned on its features for a given query */
/* this can be applied to many use cases, notably recommendations whereby we say that a:
  - query is analogous to a group (e.g. product family)
  - document is analagous to an item within a group (e.g. product)
  - label is a numeric rating of how closely the document matches the query given the features
  - the features represent 

*/

/*
The data we use is the Microsoft MSLR-10K dataset, and can be downloaded here (https://www.microsoft.com/en-us/research/project/mslr/).

The data is a LETOR data set (LEarning TO Rank), of the form: "reference lable (ie ranking given by human), query id, query-url pairs (length 136 feature vec)". 
It is commonly used for learning to rank benchmarking.

The data in this project uses just one fold of the dataset, and has been prepared separately to a relational format. 

 */
    
/************************************************************************/
/*                                                                      */
/*                  Review a snippet of the datasets                    */
/*                                                                      */
/************************************************************************/


select * from MSLR_TEST;

select * from MSLR_TRAIN;

select count(*) from mslr_test; -- 241,521

select count(*) from mslr_train; -- 723,412


/************************************************************************/
/*                                                                      */
/*                  Create Model settings and Train Model               */
/*                                                                      */
/************************************************************************/

BEGIN DBMS_DATA_MINING.DROP_MODEL('XGB_RANKING_MODEL');
EXCEPTION WHEN OTHERS THEN NULL; END;
/
DECLARE
    v_setlst DBMS_DATA_MINING.SETTING_LIST;
BEGIN
    v_setlst('ALGO_NAME')                    := 'ALGO_XGBOOST';
    v_setlst('eval_metric')                  := 'ndcg'; -- note you can do ndcg@N to specify an integer cut-off
    v_setlst('num_round')                    := '100';
    v_setlst('objective')                    := 'rank:ndcg'; -- objective function for listwise ranking. there are other options available. 
    v_setlst('eta')                          := '0.05';
    v_setlst('alpha')                        := '0.05';
    v_setlst('lambda')                        := '0.05';
    v_setlst('max_bin')                     := '350';
    v_setlst('max_depth')                    := '10';

    v_setlst('tree_method')                  := 'exact'; -- default is auto which applies heuristic based on dataset size

    DBMS_DATA_MINING.CREATE_MODEL2(
        MODEL_NAME          => 'XGB_RANKING_MODEL',
        MINING_FUNCTION     => 'REGRESSION',
        DATA_QUERY          => 'SELECT * FROM MSLR_TRAIN',
        TARGET_COLUMN_NAME  => 'LABEL', -- indicates the relevancy label of the document features for the given query
        CASE_ID_COLUMN_NAME =>  'QID', -- indicates the query ID
        SET_LIST            =>  v_setlst);
END;
/

/************************************************************************/
/*                                                                      */
/*                          View Model Tables                           */
/*                                                                      */
/************************************************************************/

-- view associated tables based on most recent model built 
select * from all_tables where owner='DATASCIENCE' and table_name like 'DM%' order by last_analyzed desc fetch first 5 rows only;

-- view model fit statistics. the ndcg indicates how well the model fits the training data in terms of ranking relevancy. a value closer to 1 is better.
select * from DM$PPXGB_RANKING_MODEL; -- ndcg = 0.66

-- view attribute importance
select * from DM$P0XGB_RANKING_MODEL order by gain desc; -- this table shows us the gain of each feature in terms of how it impacts ranking relevancy

/************************************************************************/
/*                                                                      */
/*                Make Predictions on Test Dataset                      */
/*                                                                      */
/************************************************************************/

drop table if exists mslr_score_test;
create table mslr_score_test as select prediction(XGB_RANKING_MODEL using a.*) predicted_label, a.* from mslr_test a;

-- view predictions snippet
select * from mslr_score_test order by  qid,predicted_label desc;

/************************************************************************/
/*                                                                      */
/*             Filter for Top Ranked Predictions by Group               */
/*                                                                      */
/************************************************************************/

drop table if exists mslr_top_preds;
create table mslr_top_preds as select a.*, 1 as is_top from mslr_score_test a order by qid, predicted_label desc fetch first 9999 partition by qid, 3 rows only;

-- view snippet
select * from mslr_top_preds;

/************************************************************************/
/*                                                                      */
/*             Compare how Model Improves Recommendations               */
/*                                                                      */
/************************************************************************/

select avg(label) avg_actual_label,median(label) median_actual_label,stats_mode(label) modal_actual_label from mslr_top_preds; -- mean 1.43, mode 2

select avg(label) avg_actual_label,median(label) median_actual_label,stats_mode(label) modal_actual_label from mslr_score_test; -- mean 0.67, mode 0

-- this shows that fitting a model very quickly doubles the average relevancy of the recommendations whilst also narrowing down the lsit of recommended items.

-- we can view this as a frequency table by label as well
select distinct label, count(*) count_labels from mslr_top_preds group by label order by label desc;

/************************************************************************/
/*                                                                      */
/*                             End of Script                            */
/*                                                                      */
/************************************************************************/
