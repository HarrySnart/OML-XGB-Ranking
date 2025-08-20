# Learning to Rank with Oracle Machine Learning

This repository shows an example of how you can use the LambdaMART algorithm implemented by Extreme Gradient Boosting (XGBoost) to predict ranking (relevancy) of queries given a document feature vector.

The dataset used in the script uses Fold 1 of the MSLR dataset, which can be found here: https://www.microsoft.com/en-us/research/project/mslr/

The data has been pre-processed so that it is in a relational structure.

This script can be used as a refence for recommendation use cases, such as recommending a shortlist of relevant products in a product group to a customer conditioned on the model features. 

Learning to Rank is similar to a regression model, except that it considers the relevance of other rows within the group - i.e. there is dependence amongst documents within a given query.

For more information on learning to rank visit the Oracle documentation here: https://docs.oracle.com/en/database/oracle/machine-learning/oml4sql/23/dmcon/ranking.html#GUID-ACD212DD-F13F-40E5-B365-15DB63C55B05

NOTE: The archived data contains only a subset of the original data, due to GitHub file size limits. To recreate the original data, use the notebook in the pre-processing section.


